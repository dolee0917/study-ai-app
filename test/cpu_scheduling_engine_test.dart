import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/cpu_scheduling.dart';
import 'package:study_ai_app/services/cpu_scheduling_engine.dart';

void main() {
  const example = [CpuProcess('P1', 0, 5), CpuProcess('P2', 1, 3), CpuProcess('P3', 2, 1), CpuProcess('P4', 3, 2)];
  test('수작업 예제에서 각 알고리즘의 실행 순서와 통계를 검증한다', () {
    final expected = {
      CpuAlgorithm.fcfs: ('11111222344', 4.0, 6.75, 4.0),
      CpuAlgorithm.sjf: ('11111344222', 3.25, 6.0, 3.25),
      CpuAlgorithm.srtf: ('12322441111', 2.25, 5.0, .5),
      CpuAlgorithm.rr: ('11223114421', 4.5, 7.25, 1.75),
    };
    for (final a in CpuAlgorithm.values) {
      final r = simulateCpu(a, example);
      expect(r.steps.map((s) => s.running!.substring(1)).join(), expected[a]!.$1);
      expect(r.averageWaiting, expected[a]!.$2);
      expect(r.averageTurnaround, expected[a]!.$3);
      expect(r.averageResponse, expected[a]!.$4);
      expect(r.utilization, 1);
      expect(r.steps.length, 11);
      for (final m in r.metrics) {
        expect(r.steps.where((s) => s.running == m.process.id).length, m.process.burst);
        expect(m.turnaround, m.completion - m.process.arrival);
        expect(m.waiting, m.turnaround - m.process.burst);
        expect(m.response, m.firstStart - m.process.arrival);
      }
    }
  });
  test('유휴 시간과 동시 도착, 단일 프로세스를 처리한다', () {
    for (final a in CpuAlgorithm.values) {
      final r = simulateCpu(a, [const CpuProcess('A', 2, 1)]);
      expect(r.steps.map((s) => s.running).toList(), [null, null, 'A']);
      expect(r.utilization, closeTo(1 / 3, .0001));
      expect(r.metrics.single.response, 0);
      expect(simulateCpu(a, [const CpuProcess('A', 0, 1), const CpuProcess('B', 0, 1)]).steps.first.running, 'A');
    }
  });
  test('SJF는 선점하지 않고 SRTF는 더 짧은 경우에만 선점한다', () {
    const ps = [CpuProcess('A', 0, 4), CpuProcess('B', 1, 3), CpuProcess('C', 2, 1)];
    expect(simulateCpu(CpuAlgorithm.sjf, ps).steps.map((s) => s.running).join(), 'AAAACBBB');
    expect(simulateCpu(CpuAlgorithm.srtf, ps).steps.map((s) => s.running).join(), 'AACAABBB');
  });
  test('RR은 퀀텀 종료에 동시에 도착한 작업을 재삽입보다 먼저 처리한다', () {
    final r = simulateCpu(CpuAlgorithm.rr, [const CpuProcess('A', 0, 3), const CpuProcess('B', 2, 1)], quantum: 2);
    expect(r.steps.map((s) => s.running).join(), 'AABA');
    expect(r.steps[2].ready, ['A']);
  });
  test('스냅샷은 독립적이고 입력 오류는 거부된다', () {
    final r = simulateCpu(CpuAlgorithm.fcfs, example);
    expect(r.steps.first.remaining['P1'], 4);
    expect(() => r.steps.first.remaining['P1'] = 9, throwsUnsupportedError);
    expect(() => simulateCpu(CpuAlgorithm.fcfs, []), throwsFormatException);
    expect(() => simulateCpu(CpuAlgorithm.fcfs, [const CpuProcess('A', 0, 0)]), throwsFormatException);
    expect(() => simulateCpu(CpuAlgorithm.rr, example, quantum: 0), throwsFormatException);
    expect(() => simulateCpu(CpuAlgorithm.fcfs, [const CpuProcess('A', 0, 1), const CpuProcess('A', 0, 1)]), throwsFormatException);
  });
}
