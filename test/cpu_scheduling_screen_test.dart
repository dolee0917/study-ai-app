import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/cpu_scheduling_screen.dart';
import 'package:study_ai_app/widgets/process_timeline.dart';
import 'package:study_ai_app/widgets/rr_quantum_comparison.dart';

void main() {
  testWidgets('운영체제 메뉴에서 입력, 비교, 재생 및 뒤로가기를 수행한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: EngineeringSubjectScreen(subject: engineeringSubjects.first)));
    await tester.ensureVisible(find.text('CPU 스케줄링'));
    await tester.tap(find.widgetWithText(TextButton, '실습 시작').last);
    await tester.pumpAndSettle();
    expect(find.byType(CpuSchedulingScreen), findsOneWidget);
    await tester.ensureVisible(find.text('프로세스 추가'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('프로세스 추가'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('프로세스 삭제'), findsNWidgets(2));
    await tester.tap(find.byTooltip('프로세스 삭제').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('예제 입력'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('간트 차트'), 200,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    expect(find.text('간트 차트'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('cpu-gantt-1')), matching: find.text('–')), findsOneWidget);
    expect(tester.widget<ProcessTimeline>(find.byType(ProcessTimeline)).currentTime, 1);
    final running = tester.widget<Container>(find.byKey(const ValueKey('cpu-status-P1')));
    expect((running.decoration! as BoxDecoration).color, const Color(0xFFEAF2FF));
    final notArrived = tester.widget<Container>(find.byKey(const ValueKey('cpu-status-P2')));
    expect((notArrived.decoration! as BoxDecoration).color, const Color(0xFFF1F5F9));
    await tester.ensureVisible(find.byTooltip('다음'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('다음'));
    await tester.pump();
    expect(find.textContaining('현재 시간: 2'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('cpu-gantt-1')), matching: find.text('P1')), findsOneWidget);
    expect(tester.widget<ProcessTimeline>(find.byType(ProcessTimeline)).currentTime, 2);
    final ready = tester.widget<Container>(find.byKey(const ValueKey('cpu-status-P2')));
    expect((ready.decoration! as BoxDecoration).color, const Color(0xFFFFEDD5));
    await tester.tap(find.byTooltip('자동 재생'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byTooltip('일시 정지'), findsOneWidget);
    await tester.tap(find.byTooltip('일시 정지'));
    await tester.pump();
    await tester.tap(find.text('전체 결과 보기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('알고리즘 비교'), 200,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    expect(find.text('동일 입력 · RR 타임 퀀텀: 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('자동 재생'), findsOneWidget);
    final preservedTime = tester.widget<ProcessTimeline>(find.byType(ProcessTimeline)).currentTime;
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<ProcessTimeline>(find.byType(ProcessTimeline)).currentTime, preservedTime);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(EngineeringSubjectScreen), findsOneWidget);
  });
  testWidgets('작은 화면에서 큰 글자로 CPU 설정과 실행 화면을 사용할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: const CpuSchedulingScreen()));
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    expect(find.text('전체 결과 보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('10개 프로세스 최대 시간과 확대 글자에서도 실행 화면을 표시한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640); tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!), home: const CpuSchedulingScreen()));
    await tester.tap(find.text('RR')); await tester.pumpAndSettle();
    for (var i = 1; i < 10; i++) {
      await tester.ensureVisible(find.text('프로세스 추가')); await tester.pumpAndSettle();
      await tester.tap(find.text('프로세스 추가')); await tester.pumpAndSettle();
    }
    for (var i = 0; i < 10; i++) {
      final arrival = find.widgetWithText(TextField, '도착 시간').at(i);
      await tester.ensureVisible(arrival); await tester.pumpAndSettle();
      await tester.enterText(arrival, '100');
      final burst = find.widgetWithText(TextField, '실행 시간').at(i);
      await tester.ensureVisible(burst); await tester.pumpAndSettle();
      await tester.enterText(burst, '100');
    }
    await tester.ensureVisible(find.widgetWithText(TextField, '타임 퀀텀 (1~100)')); await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '타임 퀀텀 (1~100)'), '100');
    tester.testTextInput.hide(); await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('시뮬레이션 실행')); await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행')); await tester.pumpAndSettle();
    expect(find.text('전체 결과 보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('전체 결과 보기')); await tester.pumpAndSettle();
    expect(find.text('전체 시뮬레이션 결과입니다.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('RR 입력 검증과 재생 중 화면 이탈을 처리한다', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CpuSchedulingScreen())), child: const Text('열기'))))));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('RR'));
    await tester.tap(find.text('RR'));
    await tester.pumpAndSettle();
    expect(find.text('타임 퀀텀 (1~100)'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '타임 퀀텀 (1~100)'), '0');
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pump();
    expect(find.textContaining('타임 퀀텀은 1~100'), findsOneWidget);
    await tester.tap(find.text('예제 입력'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('자동 재생'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('자동 재생'));
    await tester.pump();
    await tester.tap(find.text('전체 결과 보기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('RR 타임 퀀텀 비교'), 300,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.pump();
    expect(find.descendant(of: find.byType(RrQuantumComparison), matching: find.byType(ProcessTimeline)), findsNWidgets(2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    expect(find.text('열기'), findsOneWidget);
  });
}
