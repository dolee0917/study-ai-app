import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/services/study_auth_session.dart';
import 'package:study_ai_app/services/study_storage.dart';

StreamController<User?> installStudyTestAuth({StudyPreferences? preferences}) {
  final events = StreamController<User?>.broadcast(sync: true);
  final session = StudyAuthSession(() => StudyStorage.currentUserId(), events.stream);
  StudyStorage.configureForTesting(session: session, preferences: preferences);
  addTearDown(() async {
    await StudyStorage.resetForTesting().timeout(
      const Duration(seconds: 5),
      onTimeout: () => throw StateError('테스트 정리 중 저장 대기열이 완료되지 않았습니다.'),
    );
    await events.close();
  });
  return events;
}
