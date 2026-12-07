import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/number_conversion_screen.dart';
import 'package:study_ai_app/screens/cache_simulation_screen.dart';
import 'package:study_ai_app/screens/instruction_pipeline_screen.dart';

void main() {
  testWidgets('컴퓨터구조 세 메뉴에서 실행과 결과 화면에 진입한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final entry in <(String, Type, String, String)>[
      ('진법 변환', NumberConversionScreen, '변환 과정 확인', '변환 결과'),
      ('캐시 메모리', CacheSimulationScreen, '시뮬레이션 실행', '캐시 결과'),
      ('명령어 파이프라인', InstructionPipelineScreen, '시뮬레이션 실행', '파이프라인 결과'),
    ]) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(entry.$1), home: EngineeringSubjectScreen(subject: engineeringSubjects[1])));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(entry.$1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$1));
      await tester.pumpAndSettle();
      expect(find.byType(entry.$2), findsOneWidget);
      await tester.scrollUntilVisible(find.text(entry.$3), 300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$3));
      await tester.pumpAndSettle();
      expect(find.text('결과 확인'), findsOneWidget);
      await tester.tap(find.text('결과 확인'));
      await tester.pumpAndSettle();
      expect(find.text(entry.$4), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('파이프라인 단계 이동, 자동 재생과 화면 종료', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: InstructionPipelineScreen()));
    await tester.scrollUntilVisible(find.text('시뮬레이션 실행'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    expect(find.text('현재 사이클 1 / 8'), findsOneWidget);
    await tester.tap(find.byTooltip('다음 단계'));
    await tester.pump();
    expect(find.text('현재 사이클 2 / 8'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('재생'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('현재 사이클 3 / 8'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('작은 화면과 확대 글자에서 파이프라인을 표시한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(1.5)), child: InstructionPipelineScreen())));
    await tester.scrollUntilVisible(find.text('시뮬레이션 실행'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    expect(find.text('현재 사이클 1 / 8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
