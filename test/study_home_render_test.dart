import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/study_home_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'study_test_support.dart';

class _EmptySnapshot implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('실제 홈의 헤더는 화면 너비를 채우고 내용은 좌우 여백을 유지한다', (tester) async {
    final originalUser = StudyStorage.currentUserId;
    StudyStorage.currentUserId = () => 'alice';
    SharedPreferences.setMockInitialValues({});
    installStudyTestAuth();
    addTearDown(() => StudyStorage.currentUserId = originalUser);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(home: StudyHomeScreen(
      userId: 'alice', profileName: '스터디아', currentUidLoader: () => 'alice',
      homeExams: Stream.value([]),
      subjectsStreamLoader: (_, _) => Stream.value(_EmptySnapshot()),
      uploadScreenBuilder: (_) => const SizedBox(),
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('스터디아님, 반갑습니다.'), findsOneWidget);
    expect(find.text('등록된 과목이 없습니다.'), findsOneWidget);
    final header = find.ancestor(of: find.text('Studia'), matching: find.byWidgetPredicate(
      (widget) => widget is Container && widget.color == const Color(0xFF0B1F3B))).first;
    expect(tester.getSize(header).width, 360);
    expect(tester.getTopLeft(find.text('Studia')).dx, 16);
    expect(tester.getTopLeft(find.text('나의 과목')).dx, 16);
    expect(find.text('등록 과목 0개'), findsOneWidget);
    expect(find.text('수강 과목을 추가하고 학습을 시작해 보세요.'), findsOneWidget);
  });

  testWidgets('학습 탭은 시험 대비 메뉴를 하나로 표시하고 다른 메뉴를 유지한다', (tester) async {
    final originalUser = StudyStorage.currentUserId;
    StudyStorage.currentUserId = () => 'alice';
    SharedPreferences.setMockInitialValues({});
    installStudyTestAuth();
    addTearDown(() => StudyStorage.currentUserId = originalUser);
    await tester.pumpWidget(MaterialApp(home: StudyHomeScreen(
      userId: 'alice', currentUidLoader: () => 'alice',
      homeExams: Stream.value([]),
      subjectsStreamLoader: (_, _) => Stream.value(_EmptySnapshot()),
      uploadScreenBuilder: (_) => const SizedBox(),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('학습'));
    await tester.pumpAndSettle();
    expect(find.text('시험 대비 및 복습'), findsOneWidget);
    expect(find.text('시험 일정 관리 · 추천 복습 · 맞춤 복습'), findsOneWidget);
    expect(find.text('시험 일정 관리'), findsNothing);
    expect(find.text('오늘의 추천 복습'), findsNothing);
    expect(find.text('맞춤 복습'), findsNothing);
    expect(find.text('오답노트'), findsOneWidget);
    expect(find.text('전체 학습 기록'), findsOneWidget);
    final tile = tester.widget<ListTile>(find.ancestor(
      of: find.text('시험 대비 및 복습'), matching: find.byType(ListTile)));
    expect(tile.onTap, isNotNull);
  });
}
