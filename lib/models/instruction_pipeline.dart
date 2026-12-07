const pipelineStages = ['IF', 'ID', 'EX', 'MEM', 'WB'];
class PipelineStep {
  PipelineStep(this.cycle, Map<String, String?> stages, List<String> completed)
      : stages = Map.unmodifiable(stages), completed = List.unmodifiable(completed);
  final int cycle;
  final Map<String, String?> stages;
  final List<String> completed;
}
class PipelineResult {
  PipelineResult(this.count, this.cycleNs, List<PipelineStep> steps) : steps = List.unmodifiable(steps);
  final int count, cycleNs;
  final List<PipelineStep> steps;
  int get nonPipelineCycles => 5 * count;
  int get pipelineCycles => count + 4;
  int get nonPipelineTime => nonPipelineCycles * cycleNs;
  int get pipelineTime => pipelineCycles * cycleNs;
  double get speedup => nonPipelineCycles / pipelineCycles;
  double get cpi => pipelineCycles / count;
}
