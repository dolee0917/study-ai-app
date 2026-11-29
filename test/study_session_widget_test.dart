import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/study_session.dart';
import 'package:study_ai_app/services/study_auth_session.dart';
import 'package:study_ai_app/services/study_storage.dart';

class _CountingSession extends StudyAuthSession {
  _CountingSession(super.currentUid, super.authChanges);
  int listeners = 0;

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
}

class _Screen extends StatefulWidget {
  const _Screen();
  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> with StudySession<_Screen> {
  @override
  Widget build(BuildContext context) => Text(sessionValid ? 'active' : 'expired');
}

void main() {
  testWidgets('screen disposal removes its shared session listener', (tester) async {
    final original = StudyStorage.currentUserId;
    StudyStorage.currentUserId = () => 'alice';
    final events = StreamController<User?>.broadcast(sync: true);
    final session = _CountingSession(() => 'alice', events.stream);
    StudyStorage.configureForTesting(session: session);
    addTearDown(() async {
      await StudyStorage.resetForTesting();
      await events.close();
      StudyStorage.currentUserId = original;
    });
    await tester.pumpWidget(const MaterialApp(home: _Screen()));
    expect(session.listeners, 1);
    await tester.pumpWidget(const SizedBox());
    expect(session.listeners, 0);
  });
}
