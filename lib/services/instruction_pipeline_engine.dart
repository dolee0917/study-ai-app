import '../models/instruction_pipeline.dart';
PipelineResult simulatePipeline(int count, int cycleNs) {
  if (count < 1 || count > 20 || cycleNs < 1 || cycleNs > 1000) throw const FormatException('명령어 수는 1~20, 사이클 시간은 1~1000ns입니다.');
  return PipelineResult(count, cycleNs, [for (var cycle = 1; cycle <= count + 4; cycle++) PipelineStep(cycle,
    {for (var stage = 0; stage < 5; stage++) pipelineStages[stage]: cycle - stage >= 1 && cycle - stage <= count ? 'I${cycle - stage}' : null},
    [for (var instruction = 1; instruction <= count; instruction++) if (instruction + 4 <= cycle) 'I$instruction'])]);
}
