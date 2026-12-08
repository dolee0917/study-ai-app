import 'package:flutter/material.dart';
import '../models/shortest_path.dart';
import '../services/shortest_path_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/algorithm_practice_visuals.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class ShortestPathScreen extends StatefulWidget {
  const ShortestPathScreen({super.key});
  @override
  State<ShortestPathScreen> createState() => _ShortestPathScreenState();
}
class _EdgeInput {
  _EdgeInput(this.a, this.b, String weight) : weight = TextEditingController(text: weight);
  int a,b;
  final TextEditingController weight;
}
class _ShortestPathScreenState extends State<ShortestPathScreen> {
  int count = 5, start = 0, destination = 4, countRevision = 0;
  final edges = <_EdgeInput>[_EdgeInput(0,1,'4'), _EdgeInput(0,2,'2'), _EdgeInput(1,2,'1'), _EdgeInput(1,3,'5'), _EdgeInput(2,4,'10'), _EdgeInput(3,4,'2')];
  String? error;
  @override
  void dispose() { for (final e in edges) { e.weight.dispose(); } super.dispose(); }
  void run() {
    try {
      final parsed = <GraphEdge>[];
      for (final e in edges) {
        final weight = int.tryParse(e.weight.text);
        if (weight == null || !RegExp(r'^\d+$').hasMatch(e.weight.text)) throw const FormatException('가중치는 0~99 정수입니다.');
        parsed.add(GraphEdge(e.a,e.b,weight));
      }
      final r = simulateDijkstra(count, parsed, start, destination);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PracticeRunner(title: '다익스트라 실행', count: r.steps.length,
        stepBuilder: (_, i) { final s = r.steps[i]; return Column(children: [
          archCard([Text('단계 ${i+1} / ${r.steps.length}', style: archTitle), GraphView(result: r, step: s),
            Text('현재 노드 ${nodeName(s.current)} · 검사 간선 ${s.edge == null ? '없음' : '${nodeName(s.edge!.a)}–${nodeName(s.edge!.b)}'}'),
            Text(s.reason)]), const SizedBox(height: 16),
          archCard([const Text('노드 / 잠정 거리 / 이전 / 확정', style: archTitle), for (var n = 0; n < r.count; n++)
            Container(color: s.updated == n ? const Color(0xFFEAF2FF) : null, padding: const EdgeInsets.all(6),
              child: Text('${nodeName(n)}   /   ${s.distances[n] ?? '∞'}   /   ${s.previous[n] == null ? '–' : nodeName(s.previous[n]!)}   /   ${s.settled.contains(n) ? '확정' : '미확정'}'))]),
        ]); },
        resultBuilder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('최단 경로 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
          archCard([Text('${nodeName(r.start)} → ${nodeName(r.destination)}', style: archTitle),
            Text(r.path.isEmpty ? '경로 없음' : '경로: ${r.path.map(nodeName).join(' → ')} · 거리 ${r.last.distances[r.destination]}'),
            GraphView(result: r, step: r.last, showPath: true),
            for (var n = 0; n < r.count; n++) Text('${nodeName(n)}: ${r.last.distances[n] ?? '∞'} · 이전 ${r.last.previous[n] == null ? '–' : nodeName(r.last.previous[n]!)}')]),
          const SizedBox(height: 16), PracticeExplanationCard(request: pathExplanationRequest(r)),
        ]))))));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) {
    List<DropdownMenuItem<int>> nodes() => [for (var i = 0; i < count; i++) DropdownMenuItem(value: i, child: Text(nodeName(i)))];
    return Scaffold(backgroundColor: archBg, appBar: archAppBar('최단 경로'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      const AlgorithmOverviewCard(name: 'Dijkstra', fullName: 'Dijkstra’s Algorithm', koreanName: '다익스트라 최단 경로', category: '가중치 그래프',
        definition: '음이 아닌 간선 가중치에서 출발 노드의 최단 거리를 구합니다.', principle: '가장 가까운 미확정 노드를 선택하고 연결 간선을 완화합니다.',
        advantage: '도달 가능한 모든 노드의 최단 거리를 계산합니다.', limitation: '음수 가중치는 허용하지 않습니다. 시간 복잡도 O(V² + E)입니다.', illustration: Text('예제: A → C → B')),
      const SizedBox(height: 16), archCard([const Text('그래프 설정', style: archTitle),
        DropdownButtonFormField<int>(key: ValueKey('count-$count-$countRevision'), initialValue: count, decoration: archInput('노드 수'), items: [for (var i = 2; i <= 8; i++) DropdownMenuItem(value: i, child: Text('$i'))],
          onChanged: (v) { if (v != null) { setState(() {
            if (edges.any((e) => e.a >= v || e.b >= v)) {
              countRevision++; error = '범위를 벗어나는 노드의 간선을 먼저 수정하거나 삭제하세요.';
            } else {
              count = v;
              if (start >= count) { start = 0; }
              if (destination >= count) { destination = count-1; }
              error = null;
            }
          }); } }),
        const SizedBox(height: 12), Row(children: [Expanded(child: DropdownButtonFormField<int>(key: ValueKey('start-$start-$count'), initialValue: start, decoration: archInput('출발'), items: nodes(), onChanged: (v) { if (v != null) setState(() => start = v); })), const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<int>(key: ValueKey('destination-$destination-$count'), initialValue: destination, decoration: archInput('도착'), items: nodes(), onChanged: (v) { if (v != null) setState(() => destination = v); }))]),
        const SizedBox(height: 12), const Text('무방향 간선 · 가중치 0~99'),
        for (var i = 0; i < edges.length; i++) Row(children: [
          Expanded(child: DropdownButton<int>(value: edges[i].a, isExpanded: true, items: nodes(), onChanged: (v) { if (v != null) setState(() => edges[i].a = v); })),
          const SizedBox(width: 8), Expanded(child: DropdownButton<int>(value: edges[i].b, isExpanded: true, items: nodes(), onChanged: (v) { if (v != null) setState(() => edges[i].b = v); })),
          const SizedBox(width: 8), Expanded(child: TextField(controller: edges[i].weight, keyboardType: TextInputType.number, decoration: archInput('가중치'))),
          IconButton(tooltip: '간선 삭제', onPressed: () { final e = edges.removeAt(i); setState(() {}); WidgetsBinding.instance.addPostFrameCallback((_) => e.weight.dispose()); }, icon: const Icon(Icons.delete_outline)),
        ]),
        TextButton.icon(onPressed: () => setState(() => edges.add(_EdgeInput(0,1,'1'))), icon: const Icon(Icons.add), label: const Text('간선 추가')),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
        FilledButton(style: archButton, onPressed: run, child: const Text('시뮬레이션 실행')),
      ]),
    ])));
  }
}
