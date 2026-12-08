import 'package:flutter/material.dart';
import '../models/cache_simulation.dart';
import '../services/cache_simulation_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class CacheSimulationScreen extends StatefulWidget {
  const CacheSimulationScreen({super.key});
  @override
  State<CacheSimulationScreen> createState() => _CacheSimulationScreenState();
}
class _CacheSimulationScreenState extends State<CacheSimulationScreen> {
  final input = TextEditingController(text: '0, 1, 2, 3, 4, 0, 1, 4');
  CacheMapping mapping = CacheMapping.direct;
  int count = 4, ways = 2;
  String? error;
  @override
  void dispose() { input.dispose(); super.dispose(); }
  String label(CacheMapping m) => switch (m) { CacheMapping.direct => '직접 사상', CacheMapping.fullyAssociative => '완전 연관', CacheMapping.setAssociative => '집합 연관' };
  void run() {
    try {
      final blocks = parseCacheBlocks(input.text);
      final result = simulateCache(blocks, mapping, count, ways: ways);
      final comparison = [for (final m in CacheMapping.values) simulateCache(blocks, m, count, ways: ways)];
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _CacheRunner(result: result, comparison: comparison, blocks: blocks, ways: ways)));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('캐시 메모리'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    AlgorithmOverviewCard(name: label(mapping), fullName: switch (mapping) { CacheMapping.direct => 'Direct Mapping', CacheMapping.fullyAssociative => 'Fully Associative Mapping', CacheMapping.setAssociative => 'Set Associative Mapping' },
      koreanName: '캐시 메모리', category: '메모리 계층', definition: '메모리 블록을 캐시 라인에 배치하여 재사용합니다.',
      principle: switch (mapping) { CacheMapping.direct => '블록 번호를 라인 수로 나눈 나머지의 라인에 배치합니다.', CacheMapping.fullyAssociative => '모든 라인에서 찾고 가득 차면 가장 오래 사용하지 않은 라인을 교체합니다.', CacheMapping.setAssociative => '블록의 집합을 정하고 집합 안에서 LRU로 교체합니다.' },
      advantage: '캐시 적중 시 메모리 접근을 줄일 수 있습니다.', limitation: '읽기 접근만 다루며 쓰기 정책은 제외합니다.',
      illustration: Text(switch (mapping) { CacheMapping.direct => '예제: 블록 4 → 라인 0 (4 mod 4)', CacheMapping.fullyAssociative => '예제: 블록 4 → 모든 라인에서 탐색 → LRU', CacheMapping.setAssociative => '예제: 블록 4 → 집합 0 (4 mod 2) → 집합 내 LRU' })),
    const SizedBox(height: 16), archCard([const Text('시뮬레이션 설정', style: archTitle), const SizedBox(height: 12),
      DropdownButtonFormField<CacheMapping>(key: ValueKey(mapping), initialValue: mapping, decoration: archInput('사상 방식'),
        items: [for (final m in CacheMapping.values) DropdownMenuItem(value: m, child: Text(label(m)))], onChanged: (v) { if (v != null) setState(() => mapping = v); }),
      const SizedBox(height: 12), const Text('입력값은 바이트 주소가 아닌 메모리 블록 번호입니다.'),
      TextField(controller: input, decoration: archInput('블록 참조열'), onChanged: (_) => setState(() => error = null)), const SizedBox(height: 12),
      DropdownButtonFormField<int>(key: ValueKey('count-$count'), initialValue: count, decoration: archInput('캐시 라인 수'),
        items: [for (final n in [2,4,8,16]) DropdownMenuItem(value: n, child: Text('$n'))], onChanged: (v) { if (v != null) setState(() { count = v; if (ways > count) ways = 2; }); }),
      if (mapping == CacheMapping.setAssociative) ...[const SizedBox(height: 12), DropdownButtonFormField<int>(key: ValueKey(ways), initialValue: ways, decoration: archInput('way 수'),
        items: [for (final n in [2,4]) if (n <= count && count % n == 0) DropdownMenuItem(value: n, child: Text('$n-way'))], onChanged: (v) { if (v != null) setState(() => ways = v); })],
      if (error != null) Text(error!, style: const TextStyle(color: Color(0xFFB91C1C))),
      Wrap(spacing: 8, children: [TextButton(onPressed: () => setState(() { input.text = '0, 1, 2, 3, 4, 0, 1, 4'; count = 4; ways = 2; mapping = CacheMapping.direct; error = null; }), child: const Text('예제 불러오기')),
        TextButton(onPressed: () => setState(() { input.clear(); count = 4; ways = 2; mapping = CacheMapping.direct; error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('시뮬레이션 실행')),
    ])])));
}
class _CacheRunner extends StatelessWidget {
  const _CacheRunner({required this.result, required this.comparison, required this.blocks, required this.ways});
  final CacheResult result;
  final List<CacheResult> comparison;
  final List<int> blocks;
  final int ways;
  @override
  Widget build(BuildContext context) => PracticeRunner(title: '캐시 접근 과정', count: result.steps.length,
    stepBuilder: (context, index) {
      final step = result.steps[index];
      return Column(children: [
        archCard([Text('단계 ${index + 1} / ${result.steps.length}', style: archTitle), SingleChildScrollView(scrollDirection: Axis.horizontal, child: Text('참조열: ${blocks.join(' · ')}'))]), const SizedBox(height: 16),
        archCard([Text('CPU 요청 블록 ${step.block}', style: archTitle)]), const SizedBox(height: 16),
        archCard([const Text('메모리 블록 → 캐시 라인', style: archTitle), const SizedBox(height: 12),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [for (final b in blocks.toSet()) Container(constraints: const BoxConstraints(minHeight: 48), margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.all(8),
              color: b == step.block ? archBlue : const Color(0xFFF1F5F9), child: Text('Block $b', style: TextStyle(color: b == step.block ? Colors.white : archNavy)))]),
            CustomPaint(size: Size(64, (blocks.toSet().length > step.lines.length ? blocks.toSet().length : step.lines.length) * 52.0),
              painter: _MappingArrow(blocks.toSet().toList().indexOf(step.block), step.line)),
            Column(children: [for (var i = 0; i < step.lines.length; i++) Container(constraints: const BoxConstraints(minHeight: 48, minWidth: 120),
              margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: i == step.line ? const Color(0xFFEAF2FF) : step.lines[i].valid ? Colors.white : const Color(0xFFF1F5F9),
                border: Border.all(color: i == step.line ? archBlue : archBorder, width: i == step.line ? 2 : 1)),
              child: Text('라인 $i · ${step.lines[i].block ?? '빈 라인'}'))]),
          ]))]), const SizedBox(height: 16),
        archCard([Text(step.hit ? 'Cache Hit' : 'Cache Miss', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: step.hit ? const Color(0xFF15803D) : const Color(0xFFB91C1C))),
          Text(step.reason), Text('블록 ${step.block} mod ${result.lineCount ~/ result.ways} = 집합 ${step.set}'),
          Text('누적 Hit ${step.hits} · Miss ${step.misses}'), const SizedBox(height: 12), const Text('캐시 상태', style: archTitle),
          for (var i = 0; i < step.lines.length; i++) Text('라인 $i · valid ${step.lines[i].valid ? 1 : 0} · tag ${step.lines[i].tag ?? '–'} · block ${step.lines[i].block ?? '–'}')]),
      ]);
    },
    resultBuilder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('캐시 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      archCard([Text('총 접근 ${result.steps.length}', style: archTitle), Text('Hit ${result.hits} · Miss ${result.misses} · 실제 교체 ${result.replacements}'),
        Text('Hit Rate ${(result.hitRate * 100).toStringAsFixed(1)}% · Miss Rate ${((1-result.hitRate)*100).toStringAsFixed(1)}%')]), const SizedBox(height: 16),
      archCard([Text('사상 방식 비교 · 집합 연관 $ways-way', style: archTitle), for (final r in comparison) ...[
        Text('${switch (r.mapping) { CacheMapping.direct => '직접 사상', CacheMapping.fullyAssociative => '완전 연관', CacheMapping.setAssociative => '집합 연관' }} ${(r.hitRate*100).toStringAsFixed(1)}%'),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(minHeight: 20, value: r.hitRate,
          color: r.hitRate == comparison.map((e) => e.hitRate).reduce((a,b) => a > b ? a : b) ? archBlue : const Color(0xFF94A3B8), backgroundColor: const Color(0xFFEAF2FF))), const SizedBox(height: 12)]]),
      const SizedBox(height: 16), PracticeExplanationCard(request: cacheExplanationRequest(result, blocks, comparison)),
    ]))));
}

class _MappingArrow extends CustomPainter {
  const _MappingArrow(this.blockIndex, this.lineIndex);
  final int blockIndex, lineIndex;
  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(0, blockIndex * 52.0 + 24);
    final end = Offset(size.width - 6, lineIndex * 52.0 + 24);
    final paint = Paint()..color = archBlue..strokeWidth = 2..style = PaintingStyle.stroke;
    canvas.drawLine(start, end, paint);
    final path = Path()..moveTo(end.dx - 9, end.dy - 5)..lineTo(end.dx, end.dy)..lineTo(end.dx - 9, end.dy + 5);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant _MappingArrow oldDelegate) => blockIndex != oldDelegate.blockIndex || lineIndex != oldDelegate.lineIndex;
}
