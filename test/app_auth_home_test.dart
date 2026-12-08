import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/main.dart';
import 'package:study_ai_app/screens/study_home_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'study_test_support.dart';

class _User implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptySubjects implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final originalUser = StudyStorage.currentUserId;
  String? uid;
  late StreamController<User?> auth;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    uid = null;
    StudyStorage.currentUserId = () => uid;
    auth = installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Widget gate(Stream<User?> changes, {bool complete = true}) => MaterialApp(home: StudyAuthGate(
    authChanges: changes,
    profileStream: (_) => Stream.value({'profileCompleted': complete, 'name': '사용자'}),
    loginBuilder: (_) => const Text('로그인 화면'),
    profileSetupBuilder: (_) => const Text('프로필 설정'),
    homeBuilder: (userId, profile) => StudyHomeScreen(
      key: ValueKey(userId), userId: userId, profileName: profile['name'] as String?,
      currentUidLoader: () => uid, subjectsStreamLoader: (_, _) => Stream.value(_EmptySubjects()),
      homeExams: Stream.value([]),
      uploadScreenBuilder: (_) => const SizedBox()),
  ));

  void expectFiveTabs() {
    for (final label in ['홈', '학습', '공학 실습', '분석', '내 정보']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('학습 기록'), findsNothing);
  }

  testWidgets('앱 재시작 시 복원된 로그인은 새 5개 탭 홈을 연다', (tester) async {
    uid = 'alice';
    await tester.pumpWidget(gate(Stream.value(_User('alice'))));
    await tester.pumpAndSettle();
    expectFiveTabs();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(gate(Stream.value(_User('alice'))));
    await tester.pumpAndSettle();
    expectFiveTabs();
  });

  testWidgets('로그인, 로그아웃 및 재로그인은 같은 5개 탭 홈으로 진입한다', (tester) async {
    await tester.pumpWidget(gate(auth.stream));
    auth.add(null);
    await tester.pumpAndSettle();
    expect(find.text('로그인 화면'), findsOneWidget);
    uid = 'alice';
    auth.add(_User('alice'));
    await tester.pumpAndSettle();
    expectFiveTabs();
    uid = null;
    auth.add(null);
    await tester.pumpAndSettle();
    expect(find.text('로그인 화면'), findsOneWidget);
    uid = 'alice';
    auth.add(_User('alice'));
    await tester.pumpAndSettle();
    expectFiveTabs();
  });

  testWidgets('프로필 미완료 상태는 설정 화면으로 이동한다', (tester) async {
    uid = 'alice';
    await tester.pumpWidget(gate(Stream.value(_User('alice')), complete: false));
    await tester.pumpAndSettle();
    expect(find.text('프로필 설정'), findsOneWidget);
    expect(find.byType(StudyHomeScreen), findsNothing);
  });
}
