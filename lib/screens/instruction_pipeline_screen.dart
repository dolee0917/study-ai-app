import 'package:flutter/material.dart';
import '../models/instruction_pipeline.dart';
import '../services/instruction_pipeline_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

const pipelineStageColors = <String, Color>{'IF': Color(0xFFDBEAFE), 'ID': Color(0xFFCCFBF1), 'EX': Color(0xFFEDE9FE), 'MEM': Color(0xFFFFEDD5), 'WB': Color(0xFFDCFCE7)};
class InstructionPipelineScreen extends StatefulWidget {
  const InstructionPipelineScreen({super.key});
  @override
  State<InstructionPipelineScreen> createState() => _InstructionPipelineScreenState();
}
class _InstructionPipelineScreenState extends State<InstructionPipelineScreen> {
  final count = TextEditingController(text: '4'), cycle = TextEditingController(text: '1');
  String? error;
  @override
  void dispose() { count.dispose(); cycle.dispose(); super.dispose(); }
  void run() {
    try {
      final n = int.tryParse(count.text), ns = int.tryParse(cycle.text);
      if (n == null || ns == null || !RegExp(r'^\d+$').hasMatch(count.text) || !RegExp(r'^\d+$').hasMatch(cycle.text)) throw const FormatException('정수를 입력하세요.');
      final result = simulatePipeline(n, ns);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _PipelineRunner(result: result)));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('명령어 파이프라인'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    const AlgorithmOverviewCard(name: '명령어 파이프라인', fullName: 'Instruction Pipeline', koreanName: '5단계 파이프라인', category: '컴퓨터구조',
      definition: '명령어의 처리 단계를 겹쳐 실행하는 이상적인 모델입니다.', principle: '각 단계는 1사이클이며 IF → ID → EX → MEM → WB 순서로 진행합니다.',
      advantage: '여러 명령어를 겹쳐 처리해 처리량을 높입니다.', limitation: '해저드, 포워딩, 분기 예측은 다루지 않으며 실제 명령어를 실행하지 않습니다.',
      illustration: Text('IF → ID → EX → MEM → WB')),
    const SizedBox(height: 16), archCard([const Text('시뮬레이션 설정', style: archTitle), const SizedBox(height: 12),
      TextField(controller: count, keyboardType: TextInputType.number, decoration: archInput('명령어 수 (1~20)')), const SizedBox(height: 12),
      TextField(controller: cycle, keyboardType: TextInputType.number, decoration: archInput('사이클 시간 ns (1~1000)')),
      if (error != null) Text(error!, style: const TextStyle(color: Color(0xFFB91C1C))),
      Wrap(spacing: 8, children: [TextButton(onPressed: () => setState(() { count.text = '4'; cycle.text = '1'; error = null; }), child: const Text('예제 불러오기')),
        TextButton(onPressed: () => setState(() { count.clear(); cycle.clear(); error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('시뮬레이션 실행')),
    ])])));
}
class _PipelineRunner extends StatelessWidget {
  const _PipelineRunner({required this.result});
  final PipelineResult result;
  @override
  Widget build(BuildContext context) => PracticeRunner(title: '파이프라인 실행', count: result.steps.length,
    stepBuilder: (context, index) {
      final step = result.steps[index];
      return Column(children: [archCard([Text('현재 사이클 ${step.cycle} / ${result.pipelineCycles}', style: archTitle), const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [const SizedBox(height: 32), for (var i = 1; i <= result.count; i++) SizedBox(width: 48, height: 40, child: Center(child: Text('I$i')))]),
          Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Column(children: [
            Row(children: [for (var c = 1; c <= result.pipelineCycles; c++) SizedBox(width: 44, height: 32, child: Center(child: Text('$c', style: const TextStyle(fontSize: 12))))]),
            for (var i = 1; i <= result.count; i++) Row(children: [for (var c = 1; c <= result.pipelineCycles; c++)
              Builder(builder: (context) {
                final offset = c - i;
                final visible = c <= step.cycle && offset >= 0 && offset < 5;
                final name = visible ? pipelineStages[offset] : null;
                return Container(width: 44, height: 40, padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 1),
                  decoration: BoxDecoration(border: Border(right: BorderSide(color: c == step.cycle ? archBlue : archBorder, width: c == step.cycle ? 1.5 : 1))),
                  child: Container(alignment: Alignment.center, decoration: BoxDecoration(color: name == null ? const Color(0xFFF1F5F9) : pipelineStageColors[name],
                    borderRadius: BorderRadius.circular(4), border: c == step.cycle ? Border.all(color: archBlue, width: 2) : null),
                    child: Text(name ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: archNavy))));
              })]),
          ]))),
        ]),
      ]), const SizedBox(height: 16), archCard([const Text('현재 처리 단계', style: archTitle),
        for (final e in step.stages.entries) Text('${e.key}: ${e.value ?? '대기'}'),
        Text('완료: ${step.completed.isEmpty ? '없음' : step.completed.join(', ')}'),
        const Text('각 명령어는 사이클마다 다음 단계로 이동하고 WB에서 완료됩니다.')])]);
    },
    resultBuilder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('파이프라인 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      archCard([Text('명령어 ${result.count}개', style: archTitle),
        Text('비파이프라인 ${result.nonPipelineCycles}사이클 · ${result.nonPipelineTime}ns · CPI 5.00'),
        Text('파이프라인 ${result.pipelineCycles}사이클 · ${result.pipelineTime}ns · CPI ${result.cpi.toStringAsFixed(2)}'),
        Text('속도 향상 ${result.speedup.toStringAsFixed(2)}배'),
        const SizedBox(height: 12), const Text('비파이프라인'), const LinearProgressIndicator(value: 1, minHeight: 20, color: archNavy),
        const Text('파이프라인'), LinearProgressIndicator(value: result.pipelineCycles / result.nonPipelineCycles, minHeight: 20, color: archBlue),
        const SizedBox(height: 12), const Text('이상적 모델입니다. 데이터·제어·구조적 해저드, 포워딩과 분기 예측은 포함하지 않습니다.')]),
      const SizedBox(height: 16), PracticeExplanationCard(request: pipelineExplanationRequest(result)),
    ]))));
}
