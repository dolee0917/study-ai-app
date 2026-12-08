import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/number_conversion_screen.dart';
import 'package:study_ai_app/screens/cache_simulation_screen.dart';
import 'package:study_ai_app/screens/instruction_pipeline_screen.dart';
import 'package:study_ai_app/screens/sorting_practice_screen.dart';
import 'package:study_ai_app/screens/search_practice_screen.dart';
import 'package:study_ai_app/screens/shortest_path_screen.dart';
import 'package:study_ai_app/screens/subnetting_screen.dart';
import 'package:study_ai_app/screens/crc_simulation_screen.dart';
import 'package:study_ai_app/screens/routing_simulation_screen.dart';
import 'package:study_ai_app/screens/data_structure_screen.dart';

void main() {
  Future<void> enter(WidgetTester t, String label, String value) async {
    final target = find.widgetWithText(TextField, label);
    await t.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle();
    await t.enterText(target, value); t.testTextInput.hide(); await t.pumpAndSettle();
  }
  Future<void> select(WidgetTester t, Object key, String value) async {
    final target = find.byWidgetPredicate((widget) => widget.key is ValueKey && (widget.key as ValueKey).value == key);
    await t.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle();
    if (value == '/32') {
      t.widget<DropdownButtonFormField<int>>(target).onChanged!(32);
      await t.pumpAndSettle();
      return;
    }
    await t.tap(target); await t.pumpAndSettle();
    await t.tap(find.text(value).last); await t.pumpAndSettle();
  }
  Future<void> maxEdgeValues(WidgetTester t, String label) async {
    final fields = find.widgetWithText(TextField, label);
    final count = fields.evaluate().length;
    for (var i = 0; i < count; i++) {
      await t.ensureVisible(fields.at(i)); await t.pumpAndSettle();
      await t.enterText(fields.at(i), '99'); t.testTextInput.hide(); await t.pumpAndSettle();
    }
  }
  final cases = <(String, Widget, String, Future<void> Function(WidgetTester))>[
    ('진법 변환', const NumberConversionScreen(), '변환 과정 확인', (t) => enter(t, '입력 숫자', '4294967295')),
    ('캐시 메모리', const CacheSimulationScreen(), '시뮬레이션 실행', (t) async {
      await enter(t, '블록 참조열', List.filled(100, '65535').join(',')); await select(t, 'count-4', '16');
    }),
    ('명령어 파이프라인', const InstructionPipelineScreen(), '시뮬레이션 실행', (t) async {
      await enter(t, '명령어 수 (1~20)', '20'); await enter(t, '사이클 시간 ns (1~1000)', '1000');
    }),
    ('정렬', const SortingPracticeScreen(), '시뮬레이션 실행', (t) => enter(t, '배열 (-999~999)', List.generate(20, (i) => '${999-i}').join(','))),
    ('탐색', const SearchPracticeScreen(), '시뮬레이션 실행', (t) async {
      await enter(t, '배열', List.generate(30, (i) => '${970+i}').join(',')); await enter(t, '목표값', '999');
    }),
    ('최단 경로', const ShortestPathScreen(), '시뮬레이션 실행', (t) async {
      await select(t, 'count-5-0', '8'); await maxEdgeValues(t, '가중치');
    }),
    ('서브넷', const SubnettingScreen(), '계산 과정 확인', (t) async {
      await enter(t, 'IPv4 주소', '255.255.255.255'); await select(t, 26, '/32');
    }),
    ('CRC', const CrcSimulationScreen(), '계산 과정 확인', (t) async {
      await enter(t, '원본 데이터 (1~32비트)', List.filled(32, '1').join());
      await enter(t, '생성 다항식 (2~9비트)', '100000001');
    }),
    ('라우팅', const RoutingSimulationScreen(), '시뮬레이션 실행', (t) async {
      await select(t, 'count-4-0', '8'); await maxEdgeValues(t, '비용');
    }),
  ];
  for (final entry in cases) {
    testWidgets('${entry.$1}: 최대 입력과 320 폭·1.5배 글자', (tester) async {
      tester.view.physicalSize = const Size(320, 640); tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio); addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!), home: entry.$2));
      await tester.pumpAndSettle();
      await entry.$4(tester);
      await tester.scrollUntilVisible(find.text(entry.$3), 200, scrollable: find.byType(Scrollable).first); await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$3)); await tester.pumpAndSettle();
      expect(find.text('결과 확인'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: entry.$1);
      await tester.tap(find.text('결과 확인')); await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${entry.$1} 결과');
    });
  }
  for (final kind in StructureKind.values) {
    testWidgets('$kind: 320 폭·1.5배 글자에서 최대 입력값 연산', (tester) async {
      tester.view.physicalSize = const Size(320, 640); tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!), home: DataStructureScreen(kind: kind)));
      if (kind == StructureKind.stack || kind == StructureKind.queue) {
        final capacity = find.byType(DropdownButtonFormField<int>);
        await tester.scrollUntilVisible(capacity, 200, scrollable: find.byType(Scrollable).first); await tester.pumpAndSettle();
        await tester.tap(capacity); await tester.pumpAndSettle();
        await tester.tap(find.text('10').last); await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(find.text('실습 시작'), 200, scrollable: find.byType(Scrollable).first); await tester.pumpAndSettle();
      await tester.tap(find.text('실습 시작')); await tester.pumpAndSettle();
      final action = switch (kind) { StructureKind.stack => 'Push', StructureKind.queue => 'Enqueue', StructureKind.linkedList => '뒤 삽입', StructureKind.bst => '연산 실행' };
      final limit = kind == StructureKind.bst ? 15 : kind == StructureKind.linkedList ? 12 : 10;
      for (var i = 0; i < limit; i++) {
        await enter(tester, '데이터 (-999~999)', '${999 - i}');
        await tester.scrollUntilVisible(find.text(action), 150, scrollable: find.byType(Scrollable).first); await tester.pumpAndSettle();
        await tester.tap(find.text(action)); await tester.pump();
        final next = find.byWidgetPredicate((w) => w is IconButton && w.tooltip == '다음 단계');
        while (tester.widget<IconButton>(next).onPressed != null) { await tester.tap(next); await tester.pump(); }
      }
      expect(tester.takeException(), isNull, reason: '$kind 연산');
      await tester.tap(find.text('결과 확인')); await tester.pumpAndSettle();
      expect(find.text('실습 결과'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$kind 최대 크기 결과');
    });
  }
}
