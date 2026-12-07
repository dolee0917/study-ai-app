import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/cpu_scheduling.dart';
import 'package:study_ai_app/services/cpu_scheduling_engine.dart';
import 'package:study_ai_app/widgets/process_timeline.dart';
import 'package:study_ai_app/widgets/rr_quantum_comparison.dart';

void main() {
  const processes = [CpuProcess('P1', 0, 5), CpuProcess('P2', 1, 3), CpuProcess('P3', 2, 1), CpuProcess('P4', 3, 2)];
  test('선점과 재실행은 엔진 단계와 같고 미래 구간은 제외된다', () {
    final r = simulateCpu(CpuAlgorithm.srtf, processes);
    expect(visibleTimelineSteps(r, 4).map((s) => (s.start, s.end, s.running)).toList(),
      [(0, 1, 'P1'), (1, 2, 'P2'), (2, 3, 'P3'), (3, 4, 'P2')]);
    expect(visibleTimelineSteps(r, r.finish).last.running, 'P1');
    expect(processColor(['P1', 'P2'], 'P2'), const Color(0xFF0D9488));
    final idle = simulateCpu(CpuAlgorithm.fcfs, [const CpuProcess('A', 2, 1)]);
    expect(visibleTimelineSteps(idle, 2).every((s) => s.running == null), isTrue);
  });
  testWidgets('작은 화면과 확대 글씨에서 시간축을 스크롤하고 현재 시각을 따라간다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final r = simulateCpu(CpuAlgorithm.fcfs, [const CpuProcess('Long process name', 0, 50)]);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
      child: Scaffold(body: ProcessTimeline(result: r, currentTime: 1, controller: controller)))));
    await tester.pump();
    expect(find.byType(CustomPaint), findsWidgets);
    await tester.pumpWidget(MaterialApp(home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
      child: Scaffold(body: ProcessTimeline(result: r, currentTime: 40, controller: controller)))));
    await tester.pump();
    expect(controller.offset, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
  testWidgets('RR 비교는 동일 시간축과 스크롤을 사용하고 퀀텀 변경을 반영한다', (tester) async {
    final long = [const CpuProcess('P1', 0, 20), const CpuProcess('P2', 0, 20)];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: RrQuantumComparison(processes: long)))));
    var timelines = tester.widgetList<ProcessTimeline>(find.byType(ProcessTimeline)).toList();
    expect(timelines.length, 2);
    expect(timelines[0].totalTime, timelines[1].totalTime);
    expect(timelines[0].result.steps.take(3).map((s) => s.running), ['P1', 'P2', 'P1']);
    timelines[0].controller!.jumpTo(120);
    await tester.pump();
    expect(timelines[1].controller!.offset, 120);
    await tester.enterText(find.widgetWithText(TextField, '첫 번째 q'), '2');
    await tester.pump();
    timelines = tester.widgetList<ProcessTimeline>(find.byType(ProcessTimeline)).toList();
    expect(timelines[0].result.steps.take(3).map((s) => s.running), ['P1', 'P1', 'P2']);
    expect(timelines[0].totalTime, timelines[1].totalTime);
    expect(tester.takeException(), isNull);
  });
}
