import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/models/search_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/sorting_practice_screen.dart';
import 'package:study_ai_app/screens/search_practice_screen.dart';
import 'package:study_ai_app/screens/shortest_path_screen.dart';

void main() {
  testWidgets('세 알고리즘 실습에서 설정, 실행, 결과로 이동한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final entry in <(String,Type,String)>[
      ('정렬 알고리즘', SortingPracticeScreen, '정렬 결과'),
      ('탐색 알고리즘', SearchPracticeScreen, '탐색 결과'),
      ('최단 경로', ShortestPathScreen, '최단 경로 결과'),
    ]) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(entry.$1), home: EngineeringSubjectScreen(subject: engineeringSubjects[2])));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$1));
      await tester.pumpAndSettle();
      expect(find.byType(entry.$2), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '${entry.$1} 설정');
      await tester.scrollUntilVisible(find.text('시뮬레이션 실행'), 300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('시뮬레이션 실행'));
      await tester.pumpAndSettle();
      expect(find.text('결과 확인'), findsOneWidget);
      final issue = tester.takeException();
      expect(issue, isNull, reason: '${entry.$1} 실행');
      await tester.tap(find.text('결과 확인'));
      await tester.pumpAndSettle();
      expect(find.text(entry.$3), findsOneWidget);
      if (entry.$1 == '최단 경로') expect(find.textContaining('A → C → B → D → E'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: entry.$1);
    }
  });
  testWidgets('정렬되지 않은 배열의 이진 탐색을 차단하고 명시적으로 정렬한다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchPracticeScreen()));
    await tester.scrollUntilVisible(find.text('배열 정렬'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '배열'), '3, 1, 2');
    final dropdown = find.byType(DropdownButtonFormField<SearchAlgorithm>);
    await tester.scrollUntilVisible(dropdown, -250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Binary Search').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pump();
    expect(find.textContaining('오름차순 배열이 필요'), findsOneWidget);
    await tester.tap(find.text('배열 정렬'));
    await tester.pump();
    expect(find.text('1, 2, 3'), findsOneWidget);
  });
  testWidgets('정렬 재생 및 화면 종료 시 타이머를 정리한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: SortingPracticeScreen()));
    await tester.scrollUntilVisible(find.text('시뮬레이션 실행'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    expect(find.textContaining('단계 1 /'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('재생'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('단계 2 /'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('작은 화면과 확대 글자에서 최단 경로 설정을 표시한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(1.5)), child: ShortestPathScreen())));
    await tester.scrollUntilVisible(find.text('시뮬레이션 실행'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
