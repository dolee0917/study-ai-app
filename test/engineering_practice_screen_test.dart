import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/studia_tab_shell.dart';

void main() {
  test('요청한 5개 과목과 실습 주제를 제공한다', () {
    expect(engineeringSubjects.map((s) => s.name),
      ['운영체제', '컴퓨터구조', '알고리즘', '네트워크', '자료구조']);
    expect(engineeringSubjects.map((s) => s.topics.map((t) => t.name).toList()).toList(), [
      ['페이지 교체 알고리즘', 'CPU 스케줄링'], ['진법 변환', '캐시 메모리', '명령어 파이프라인'],
      ['정렬 알고리즘', '탐색 알고리즘', '최단 경로'], ['서브넷 계산', 'CRC 오류 검출', '라우팅 알고리즘'],
      ['스택', '큐', '연결 리스트', '트리'],
    ]);
    expect(engineeringSubjects.first.topics.first.details, 'FIFO · LRU · OPT · CLOCK');
    expect(engineeringSubjects.first.topics.last.details, 'FCFS · SJF · SRTF · RR');
  });

  Widget app() => MaterialApp(home: StudiaTabShell(pages: [
    (_) => const Scaffold(body: TextField()),
    (_) => const SizedBox(),
    (_) => const EngineeringPracticeScreen(),
    (_) => const SizedBox(),
    (_) => const SizedBox(),
  ]));

  testWidgets('5개 과목에서 각 실습 메뉴로 이동하고 준비 상태를 표시한다', (tester) async {
    await tester.pumpWidget(app());
    await tester.enterText(find.byType(TextField), '유지할 입력');
    await tester.tap(find.text('공학 실습'));
    await tester.pumpAndSettle();
    for (final subject in engineeringSubjects) {
      final card = find.text(subject.name);
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(EngineeringSubjectScreen), findsOneWidget);
      expect(find.text('공학 실습'), findsNothing);
      for (final topic in subject.topics) {
        await tester.ensureVisible(find.text(topic.name));
        expect(find.text(topic.name), findsOneWidget);
        if (subject.name == '운영체제') expect(find.text(topic.priority || topic.name == 'CPU 스케줄링' ? '실습 가능' : '준비 중'), findsWidgets);
        if (topic.details != null) expect(find.text(topic.details!), findsOneWidget);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EngineeringPracticeScreen), findsOneWidget);
    }
    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    expect(find.text('유지할 입력'), findsOneWidget);
    await tester.tap(find.text('공학 실습'));
    await tester.pumpAndSettle();
    expect(find.byType(EngineeringPracticeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('작은 화면과 시스템 내비게이션 영역에서 스크롤할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: 30);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(app());
    await tester.tap(find.text('공학 실습'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('자료구조'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('자료구조'));
    await tester.pumpAndSettle();
    expect(find.text('스택'), findsOneWidget);
    expect(find.text('트리'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('15개 실습 메뉴는 각각 하위 실습 화면으로 이동한다', (tester) async {
    var visited = 0;
    for (final subject in engineeringSubjects) {
      for (var i = 0; i < subject.topics.length; i++) {
        await tester.pumpWidget(MaterialApp(home: EngineeringSubjectScreen(subject: subject)));
        await tester.pumpAndSettle();
        final target = subject.name == '운영체제'
            ? find.widgetWithText(TextButton, '실습 시작').at(i)
            : find.text(subject.topics[i].name);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(EngineeringSubjectScreen), findsNothing);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(tester.takeException(), isNull);
        visited++;
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    }
    expect(visited, 15);
  });
}
