import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/services/study_auth_session.dart';
import 'package:study_ai_app/services/study_storage.dart';

class _User implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preferences implements StudyPreferences {
  final values = <String, String>{};
  Completer<void>? readGate;
  Completer<void>? writeGate;
  Completer<void>? readStarted;
  Completer<void>? writeStarted;
  bool failNextWrite = false;
  void Function()? afterRead;

  @override
  Future<String?> getString(String key) async {
    if (readStarted != null && !readStarted!.isCompleted) readStarted!.complete();
    final gate = readGate;
    if (gate != null) await gate.future;
    final value = values[key];
    afterRead?.call();
    return value;
  }

  @override
  Future<bool> setString(String key, String value) async {
    if (writeStarted != null && !writeStarted!.isCompleted) writeStarted!.complete();
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (failNextWrite) {
      failNextWrite = false;
      return false;
    }
    values[key] = value;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalUser = StudyStorage.currentUserId;
  late String? uid;
  late StreamController<User?> events;
  late _Preferences prefs;

  void change(String? next) {
    uid = next;
    events.add(next == null ? null : _User(next));
  }

  Future<void> quiz(String file) => StudyStorage.saveQuizResult(
    fileName: file, answers: [], correctCount: 0);

  setUp(() {
    uid = 'alice';
    StudyStorage.currentUserId = () => uid;
    events = StreamController<User?>.broadcast(sync: true);
    prefs = _Preferences();
    StudyStorage.configureForTesting(
      session: StudyAuthSession(() => uid, events.stream), preferences: prefs);
  });

  tearDown(() async {
    await StudyStorage.resetForTesting();
    await events.close();
    StudyStorage.currentUserId = originalUser;
  });

  test('account changes while a write waits behind an in-flight write', () async {
    prefs.writeGate = Completer<void>();
    prefs.writeStarted = Completer<void>();
    final first = quiz('first');
    await prefs.writeStarted!.future;
    final firstError = expectLater(first, throwsStateError);
    final second = quiz('second');
    final secondError = expectLater(second, throwsStateError);
    change('bob');
    prefs.writeGate!.complete();
    await Future.wait([firstError, secondError]);
    final saved = jsonDecode(prefs.values['quiz_results']!) as List;
    expect(saved.single['fileName'], 'first');
    expect(saved.single['userId'], 'alice');
  });

  test('account change during read and immediately after read aborts before write', () async {
    prefs.readGate = Completer<void>();
    prefs.readStarted = Completer<void>();
    final pending = quiz('read');
    final failure = expectLater(pending, throwsStateError);
    await prefs.readStarted!.future;
    change('bob');
    prefs.readGate!.complete();
    await failure;
    expect(prefs.values['quiz_results'], isNull);

    change('alice');
    prefs.readGate = null;
    prefs.afterRead = () => change('bob');
    await expectLater(quiz('before-write'), throwsStateError);
    expect(prefs.values['quiz_results'], isNull);
  });

  test('A to B to A during write reports error but retains original owner; retry duplicates', () async {
    prefs.writeGate = Completer<void>();
    prefs.writeStarted = Completer<void>();
    final pending = quiz('same');
    final failure = expectLater(pending, throwsStateError);
    await prefs.writeStarted!.future;
    change('bob');
    change('alice');
    prefs.writeGate!.complete();
    await failure;
    var saved = jsonDecode(prefs.values['quiz_results']!) as List;
    expect(saved.single['userId'], 'alice');
    prefs.writeGate = null;
    await quiz('same');
    saved = jsonDecode(prefs.values['quiz_results']!) as List;
    expect(saved.length, 2);
    expect(saved.every((item) => item['userId'] == 'alice'), isTrue);
  });

  test('concurrent saves preserve other owners and ownerless records', () async {
    final other = {'id': 'bob', 'userId': 'bob', 'answers': []};
    final legacy = {'id': 'legacy', 'answers': []};
    prefs.values['quiz_results'] = jsonEncode([other, legacy]);
    await Future.wait([for (var i = 0; i < 6; i++) quiz('$i')]);
    final saved = jsonDecode(prefs.values['quiz_results']!) as List;
    expect(saved.length, 8);
    expect(saved.where((item) => item['userId'] == 'alice').length, 6);
    final otherRecords = saved.where((item) => item['id'] == 'bob');
    final legacyRecords = saved.where((item) => item['id'] == 'legacy');
    expect(otherRecords, hasLength(1));
    expect(legacyRecords, hasLength(1));
    expect(otherRecords.single, equals(other));
    expect(legacyRecords.single, equals(legacy));
    final ids = saved.where((item) => item['userId'] == 'alice')
        .map((item) => item['id']).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('failed write releases the queue for the next operation', () async {
    prefs.failNextWrite = true;
    final failure = expectLater(quiz('fail'), throwsException);
    final success = quiz('success');
    await failure;
    await success;
    final saved = jsonDecode(prefs.values['quiz_results']!) as List;
    expect(saved.single['fileName'], 'success');
  });

  test('controlled note read rejects a changed account and preserves data', () async {
    final raw = jsonEncode([{'id': 'a', 'userId': 'alice'}, {'id': 'old'}]);
    prefs.values['study_notes'] = raw;
    prefs.readGate = Completer<void>();
    prefs.readStarted = Completer<void>();
    final pending = StudyStorage.loadNotes();
    final failure = expectLater(pending, throwsStateError);
    await prefs.readStarted!.future;
    change('bob');
    prefs.readGate!.complete();
    await failure;
    expect(prefs.values['study_notes'], raw);
  });
}
