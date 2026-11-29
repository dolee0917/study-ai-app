import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/services/study_auth_session.dart';

class _User implements User {
  _User(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late String? uid;
  late StreamController<User?> events;
  late StudyAuthSession session;

  setUp(() {
    uid = 'alice';
    events = StreamController<User?>.broadcast(sync: true);
    session = StudyAuthSession(() => uid, events.stream);
  });

  tearDown(() async {
    session.dispose();
    await events.close();
  });

  void change(String? value) {
    uid = value;
    events.add(value == null ? null : _User(value));
  }

  test('initial and repeated identical events do not invalidate a snapshot', () {
    final before = session.capture();
    events.add(_User('alice'));
    events.add(_User('alice'));
    expect(session.capture().version, before.version);
    expect(session.isValid(before), isTrue);
  });

  test('A to B invalidates A and permits a newly captured B session', () {
    final alice = session.capture();
    change('bob');
    expect(session.isValid(alice), isFalse);
    expect(() => session.check(alice), throwsStateError);
    expect(session.isValid(session.capture()), isTrue);
  });

  test('A to B to A never reactivates the original session', () {
    final alice = session.capture();
    change('bob');
    final bob = session.capture();
    change('alice');
    expect(session.isValid(alice), isFalse);
    expect(session.isValid(bob), isFalse);
    expect(session.isValid(session.capture()), isTrue);
  });

  test('logout and same-account login invalidate the old session', () {
    final before = session.capture();
    change(null);
    expect(session.isValid(before), isFalse);
    change('alice');
    expect(session.isValid(before), isFalse);
    expect(session.isValid(session.capture()), isTrue);
  });

  test('stream errors invalidate snapshots and block new captures', () {
    final before = session.capture();
    events.addError(StateError('auth unavailable'));
    expect(session.isValid(before), isFalse);
    expect(session.capture, throwsStateError);
  });

  test('removed listeners are not called and disposal cancels subscription', () async {
    var calls = 0;
    void listener() => calls++;
    session.addListener(listener);
    change('bob');
    expect(calls, 1);
    session.removeListener(listener);
    change('alice');
    expect(calls, 1);
    session.dispose();
    expect(events.hasListener, isFalse);
    // The shared tearDown still owns a live, disposable instance.
    session = StudyAuthSession(() => uid, events.stream);
  });
}
