enum CpuAlgorithm { fcfs, sjf, srtf, rr }

class CpuProcess {
  const CpuProcess(this.id, this.arrival, this.burst);
  final String id;
  final int arrival;
  final int burst;
}

class CpuStep {
  CpuStep({required this.start, required this.end, required this.running,
    required List<String> ready, required Map<String, int> remaining,
    required List<String> completed, required this.reason})
      : ready = List.unmodifiable(ready), remaining = Map.unmodifiable(remaining),
        completed = List.unmodifiable(completed);
  final int start, end;
  final String? running;
  final List<String> ready, completed;
  final Map<String, int> remaining;
  final String reason;
}

class CpuMetrics {
  const CpuMetrics(this.process, this.firstStart, this.completion);
  final CpuProcess process;
  final int firstStart, completion;
  int get turnaround => completion - process.arrival;
  int get waiting => turnaround - process.burst;
  int get response => firstStart - process.arrival;
}

class CpuResult {
  CpuResult(this.algorithm, List<CpuStep> steps, List<CpuMetrics> metrics)
      : steps = List.unmodifiable(steps), metrics = List.unmodifiable(metrics);
  final CpuAlgorithm algorithm;
  final List<CpuStep> steps;
  final List<CpuMetrics> metrics;
  int get finish => steps.last.end;
  double get utilization => metrics.fold<int>(0, (v, m) => v + m.process.burst) / finish;
  double get averageWaiting => metrics.fold<int>(0, (v, m) => v + m.waiting) / metrics.length;
  double get averageTurnaround => metrics.fold<int>(0, (v, m) => v + m.turnaround) / metrics.length;
  double get averageResponse => metrics.fold<int>(0, (v, m) => v + m.response) / metrics.length;
}
