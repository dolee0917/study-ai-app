import '../models/cpu_scheduling.dart';

CpuResult simulateCpu(CpuAlgorithm algorithm, List<CpuProcess> processes, {int quantum = 2}) {
  if (processes.isEmpty || processes.length > 10 || quantum < 1 || quantum > 100 ||
      processes.any((p) => p.id.trim().isEmpty || p.arrival < 0 || p.arrival > 100 || p.burst < 1 || p.burst > 100) ||
      processes.map((p) => p.id).toSet().length != processes.length) {
    throw const FormatException('프로세스와 입력 범위를 확인하세요.');
  }
  final n = processes.length;
  final remaining = processes.map((p) => p.burst).toList();
  final first = List<int?>.filled(n, null);
  final completion = List<int?>.filled(n, null);
  final arrived = List<bool>.filled(n, false);
  final ready = <int>[];
  final steps = <CpuStep>[];
  var time = 0;
  int? running;
  var slice = 0;
  void admit() {
    final incoming = [for (var i = 0; i < n; i++) if (!arrived[i] && processes[i].arrival <= time) i];
    incoming.sort((a, b) { final c = processes[a].arrival.compareTo(processes[b].arrival); return c != 0 ? c : a.compareTo(b); });
    for (final i in incoming) { arrived[i] = true; ready.add(i); }
  }
  int order(int a, int b) { final c = processes[a].arrival.compareTo(processes[b].arrival); return c != 0 ? c : a.compareTo(b); }
  while (completion.any((v) => v == null)) {
    admit();
    String? preempted;
    if (algorithm == CpuAlgorithm.srtf && running != null && ready.isNotEmpty) {
      ready.sort((a, b) { final c = remaining[a].compareTo(remaining[b]); return c != 0 ? c : order(a, b); });
      if (remaining[ready.first] < remaining[running]) { preempted = processes[running].id; ready.add(running); running = null; }
    }
    if (running == null && ready.isNotEmpty) {
      if (algorithm == CpuAlgorithm.sjf || algorithm == CpuAlgorithm.srtf) {
        ready.sort((a, b) { final c = remaining[a].compareTo(remaining[b]); return c != 0 ? c : order(a, b); });
      }
      running = ready.removeAt(0);
      first[running] ??= time;
      slice = 0;
    }
    final active = running;
    final snapshotReady = [for (final i in ready) processes[i].id];
    if (active != null) { remaining[active]--; slice++; }
    time++;
    if (active != null && remaining[active] == 0) { completion[active] = time; running = null; }
    if (active != null && running != null && algorithm == CpuAlgorithm.rr && slice == quantum) {
      admit();
      ready.add(active);
      running = null;
    }
    steps.add(CpuStep(start: time - 1, end: time, running: active == null ? null : processes[active].id,
      ready: snapshotReady, remaining: {for (var i = 0; i < n; i++) processes[i].id: remaining[i]},
      completed: [for (var i = 0; i < n; i++) if (completion[i] != null) processes[i].id],
      reason: active == null ? '준비된 프로세스가 없어 CPU가 대기합니다.' : preempted != null ?
        '남은 시간이 더 짧아 $preempted을(를) 선점하고 ${processes[active].id}을(를) 실행합니다.' :
        completion[active] != null ? '${processes[active].id} 실행을 완료했습니다.' :
        algorithm == CpuAlgorithm.rr && running == null ? '타임 퀀텀이 끝나 준비 큐 뒤로 이동합니다.' : '${processes[active].id}을(를) 실행합니다.'));
  }
  return CpuResult(algorithm, steps, [for (var i = 0; i < n; i++) CpuMetrics(processes[i], first[i]!, completion[i]!)]);
}
