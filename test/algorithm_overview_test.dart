import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/algorithm_overview.dart';
import 'package:study_ai_app/models/cpu_scheduling.dart';
import 'package:study_ai_app/models/page_replacement.dart';
import 'package:study_ai_app/screens/cpu_scheduling_screen.dart';
import 'package:study_ai_app/screens/page_replacement_screen.dart';
import 'package:study_ai_app/widgets/algorithm_illustration.dart';
import 'package:study_ai_app/widgets/algorithm_overview_card.dart';

void main() {
  test('8개 알고리즘의 핵심 조건을 설명한다', () {
    expect(cpuAlgorithmOverviews.length, 4);
    expect(pageAlgorithmOverviews.length, 4);
    expect(cpuAlgorithmOverviews[CpuAlgorithm.fcfs]!.category, contains('비선점'));
    expect(cpuAlgorithmOverviews[CpuAlgorithm.sjf]!.limitation, contains('추정'));
    expect(cpuAlgorithmOverviews[CpuAlgorithm.srtf]!.principle, contains('같으면'));
    expect(cpuAlgorithmOverviews[CpuAlgorithm.rr]!.principle, contains('먼저'));
    expect(pageAlgorithmOverviews[PageAlgorithm.fifo]!.principle, contains('적중해도'));
    expect(pageAlgorithmOverviews[PageAlgorithm.lru]!.principle, contains('적중할 때도'));
    expect(pageAlgorithmOverviews[PageAlgorithm.opt]!.limitation, contains('미래'));
    expect(pageAlgorithmOverviews[PageAlgorithm.clock]!.principle, contains('1은 0'));
    expect(pageAlgorithmOverviews[PageAlgorithm.clock]!.fullName, 'Clock page replacement');
  });
  testWidgets('8개 설명과 예시 및 장점 펼치기를 작은 화면에서 표시한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final data in [...cpuAlgorithmOverviews.values, ...pageAlgorithmOverviews.values]) {
      await tester.pumpWidget(MaterialApp(home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: Scaffold(body: SingleChildScrollView(child: AlgorithmOverviewSection(overview: data))))));
      await tester.pumpAndSettle();
      expect(find.text(data.definition), findsOneWidget);
      expect(find.text(data.principle), findsOneWidget);
      expect(find.text('개념 예시 · 실제 시뮬레이션 결과가 아닙니다'), findsOneWidget);
      expect(find.text(data.advantage), findsNothing);
      await tester.ensureVisible(find.text('장점 및 주의사항'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('장점 및 주의사항'));
      await tester.pumpAndSettle();
      expect(find.text(data.advantage), findsOneWidget);
      expect(find.text(data.limitation), findsOneWidget);
      await tester.ensureVisible(find.text('장점 및 주의사항'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('장점 및 주의사항'));
      await tester.pumpAndSettle();
      expect(find.text(data.advantage), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('두 시뮬레이션에서 알고리즘을 바꾸면 카드와 그림이 갱신된다', (tester) async {
    for (final screen in [const CpuSchedulingScreen(), const PageReplacementScreen()]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      final cpu = screen is CpuSchedulingScreen;
      expect(tester.widget<AlgorithmOverviewCard>(find.byType(AlgorithmOverviewCard)).name, cpu ? 'FCFS' : 'FIFO');
      final dropdown = find.byType(DropdownButtonFormField<CpuAlgorithm>);
      final selection = cpu ? dropdown : find.byType(DropdownButtonFormField<PageAlgorithm>);
      await tester.ensureVisible(selection);
      await tester.pumpAndSettle();
      await tester.tap(selection);
      await tester.pumpAndSettle();
      await tester.tap(find.text(cpu ? 'SRTF' : 'CLOCK').last);
      await tester.pumpAndSettle();
      final card = tester.widget<AlgorithmOverviewCard>(find.byType(AlgorithmOverviewCard));
      expect(card.name, cpu ? 'SRTF' : 'CLOCK');
      expect(tester.widget<AlgorithmIllustration>(find.byType(AlgorithmIllustration)).overview.name, card.name);
    }
  });
}
