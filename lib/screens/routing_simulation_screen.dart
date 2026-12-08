import 'package:flutter/material.dart';
import '../models/shortest_path.dart';
import '../models/routing_simulation.dart';
import '../services/shortest_path_engine.dart';
import '../services/routing_simulation_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';
import '../widgets/routing_graph.dart';

enum _RoutingMode { linkState, distanceVector }
class _LinkInput {
  _LinkInput(this.a, this.b, String cost) : cost = TextEditingController(text: cost);
  int a,b;
  final TextEditingController cost;
}
class RoutingSimulationScreen extends StatefulWidget {
  const RoutingSimulationScreen({super.key});
  @override
  State<RoutingSimulationScreen> createState() => _RoutingSimulationScreenState();
}
class _RoutingSimulationScreenState extends State<RoutingSimulationScreen> {
  int count = 4, start = 0, destination = 3, revision = 0;
  _RoutingMode mode = _RoutingMode.linkState;
  final links = <_LinkInput>[_LinkInput(0,1,'2'),_LinkInput(0,2,'5'),_LinkInput(1,2,'1'),_LinkInput(1,3,'6'),_LinkInput(2,3,'2')];
  String? error;
  @override
  void dispose() { for (final l in links) { l.cost.dispose(); } super.dispose(); }
  void run() {
    try {
      final edges = <GraphEdge>[];
      for (final l in links) {
        final cost = int.tryParse(l.cost.text);
        if (cost == null || !RegExp(r'^\d+$').hasMatch(l.cost.text) || cost < 1 || cost > 99) throw const FormatException('링크 비용은 1~99 정수입니다.');
        edges.add(GraphEdge(l.a,l.b,cost));
      }
      final ls = simulateDijkstra(count, edges, start, destination);
      final dv = simulateDistanceVector(count, edges);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _RoutingRunner(mode: mode, ls: ls, dv: dv)));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) {
    List<DropdownMenuItem<int>> nodes() => [for (var i = 0; i < count; i++) DropdownMenuItem(value: i, child: Text(nodeName(i)))];
    return Scaffold(backgroundColor: archBg, appBar: archAppBar('라우팅 알고리즘'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      AlgorithmOverviewCard(name: mode == _RoutingMode.linkState ? 'Link State' : 'Distance Vector', fullName: mode == _RoutingMode.linkState ? 'Link State Routing' : 'Distance Vector Routing', koreanName: mode == _RoutingMode.linkState ? '링크 상태 라우팅' : '거리 벡터 라우팅', category: '라우팅 알고리즘',
        definition: '링크 비용을 이용해 목적지까지의 경로를 계산합니다.', principle: mode == _RoutingMode.linkState ? '전체 토폴로지를 알고 다익스트라로 최단 경로를 계산합니다.' : '이전 라운드의 이웃 거리 벡터를 이용해 동기식으로 갱신합니다.',
        advantage: '목적지별 비용과 다음 홉을 비교할 수 있습니다.', limitation: 'OSPF나 RIP 전체 구현이 아니며 링크 장애 후 프로토콜 동작은 다루지 않습니다.', illustration: const Text('예제: A → B → C → D')),
      const SizedBox(height: 16), archCard([const Text('라우팅 설정', style: archTitle),
        DropdownButtonFormField<_RoutingMode>(initialValue: mode, isExpanded: true, decoration: archInput('방식'), items: const [DropdownMenuItem(value: _RoutingMode.linkState, child: Text('Link State')), DropdownMenuItem(value: _RoutingMode.distanceVector, child: Text('Distance Vector'))], onChanged: (v) { if (v != null) setState(() => mode = v); }),
        const SizedBox(height: 12), DropdownButtonFormField<int>(key: ValueKey('count-$count-$revision'), initialValue: count, decoration: archInput('라우터 수'), items: [for (var i = 2; i <= 8; i++) DropdownMenuItem(value: i, child: Text('$i'))], onChanged: (v) {
          if (v == null) return;
          setState(() { if (links.any((l) => l.a >= v || l.b >= v)) { revision++; error = '범위를 벗어나는 링크를 먼저 수정하거나 삭제하세요.'; } else { count = v; if (start >= v) { start = 0; } if (destination >= v) { destination = v-1; } error = null; } });
        }),
        const SizedBox(height: 12), Row(children: [Expanded(child: DropdownButtonFormField<int>(key: ValueKey('s-$start-$count'), initialValue: start, decoration: archInput('출발'), items: nodes(), onChanged: (v) { if (v != null) setState(() => start = v); })), const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<int>(key: ValueKey('d-$destination-$count'), initialValue: destination, decoration: archInput('도착'), items: nodes(), onChanged: (v) { if (v != null) setState(() => destination = v); }))]),
        const SizedBox(height: 12), const Text('무방향 링크 · 비용 1~99'),
        for (var i = 0; i < links.length; i++) Row(children: [
          Expanded(child: DropdownButton<int>(value: links[i].a, isExpanded: true, items: nodes(), onChanged: (v) { if (v != null) setState(() => links[i].a = v); })), const SizedBox(width: 8),
          Expanded(child: DropdownButton<int>(value: links[i].b, isExpanded: true, items: nodes(), onChanged: (v) { if (v != null) setState(() => links[i].b = v); })), const SizedBox(width: 8),
          Expanded(child: TextField(controller: links[i].cost, keyboardType: TextInputType.number, decoration: archInput('비용'))),
          IconButton(tooltip: '링크 삭제', onPressed: () { final link = links.removeAt(i); setState(() {}); WidgetsBinding.instance.addPostFrameCallback((_) => link.cost.dispose()); }, icon: const Icon(Icons.delete_outline)),
        ]),
        TextButton.icon(onPressed: () => setState(() => links.add(_LinkInput(0,1,'1'))), icon: const Icon(Icons.add), label: const Text('링크 추가')),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
        FilledButton(style: archButton, onPressed: run, child: const Text('시뮬레이션 실행')),
      ])
    ])));
  }
}
class _RoutingRunner extends StatefulWidget {
  const _RoutingRunner({required this.mode, required this.ls, required this.dv});
  final _RoutingMode mode;
  final PathResult ls;
  final DistanceVectorResult dv;
  @override
  State<_RoutingRunner> createState() => _RoutingRunnerState();
}
class _RoutingRunnerState extends State<_RoutingRunner> {
  late int router;
  @override
  void initState() { super.initState(); router = widget.ls.start; }
  List<int?> lsHops(PathStep step) => [for (var d = 0; d < widget.ls.count; d++) _hop(step, d)];
  int? _hop(PathStep step, int destination) {
    if (destination == widget.ls.start || step.distances[destination] == null) return null;
    var current = destination;
    final seen = <int>{};
    while (step.previous[current] != widget.ls.start) {
      if (!seen.add(current) || step.previous[current] == null) return null;
      current = step.previous[current]!;
    }
    return current;
  }
  Widget table(List<int?> costs, List<int?> hops, {Set<int> changed = const {}}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('목적지       Next Hop       비용', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
    for (var d = 0; d < widget.ls.count; d++) Container(constraints: const BoxConstraints(minHeight: 44), alignment: Alignment.centerLeft,
      color: changed.contains(d) ? const Color(0xFFEAF2FF) : null,
      child: Text('${nodeName(d)}                 ${hops[d] == null ? '–' : nodeName(hops[d]!)}                 ${costs[d] ?? '∞'}',
        style: TextStyle(fontSize: 14, color: changed.contains(d) ? archBlue : archNavy, fontWeight: changed.contains(d) ? FontWeight.w600 : FontWeight.normal)))
  ]);
  @override
  Widget build(BuildContext context) {
    final ls = widget.ls, dv = widget.dv, isLs = widget.mode == _RoutingMode.linkState;
    return PracticeRunner(title: isLs ? 'Link State 실행' : 'Distance Vector 실행', count: isLs ? ls.steps.length : dv.rounds.length,
      stepBuilder: (_, index) {
        final state = ls.steps[isLs ? index : 0];
        final round = dv.rounds[isLs ? 0 : index];
        final changes = round.changes.where((c) => c.router == router).toList();
        return Column(children: [archCard([Text(isLs ? '단계 ${index+1} / ${ls.steps.length}' : '거리 벡터 라운드 ${round.round}', style: archTitle),
          RoutingGraph(count: ls.count, edges: ls.edges, current: isLs ? state.current : router, active: isLs ? state.edge : null),
          if (isLs) Text(state.reason) else ...[
            DropdownButton<int>(value: router, items: [for (var i = 0; i < ls.count; i++) DropdownMenuItem(value: i, child: Text('라우터 ${nodeName(i)}'))], onChanged: (v) { if (v != null) setState(() => router = v); }),
            if (changes.isEmpty) const Text('이 라운드에서 선택한 라우터의 갱신이 없습니다.') else for (final c in changes)
              Text('${nodeName(c.router)} → ${nodeName(c.destination)}: 기존 ${c.oldCost ?? '∞'}, ${nodeName(c.via)} 경유 ${c.linkCost} + ${c.neighborCost} = ${c.newCost}, Next Hop ${c.oldHop == null ? '–' : nodeName(c.oldHop!)} → ${nodeName(c.newHop!)}'),
          ],
          const SizedBox(height: 12), if (isLs) table(state.distances, lsHops(state), changed: {if (state.updated != null) state.updated!}) else table(round.costs[router], round.hops[router], changed: changes.map((c) => c.destination).toSet()),
        ])]);
      },
      resultBuilder: (_) {
        final path = isLs ? ls.path : routingPath(dv, ls.start, ls.destination);
        final costs = isLs ? ls.last.distances : dv.last.costs[ls.start];
        final hops = isLs ? lsHops(ls.last) : dv.last.hops[ls.start];
        return Scaffold(backgroundColor: archBg, appBar: archAppBar('라우팅 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
          archCard([Text('${nodeName(ls.start)} → ${nodeName(ls.destination)}', style: archTitle), Text(path.isEmpty ? '경로 없음' : '${path.map(nodeName).join(' → ')} · 비용 ${costs[ls.destination]}'),
            RoutingGraph(count: ls.count, edges: ls.edges, path: path), table(costs, hops),
            if (!isLs) Text(dv.converged ? '${dv.last.round}라운드에서 수렴' : '${dv.last.round}라운드 제한 도달 · 미수렴'),
            const SizedBox(height: 12), const Text('Link State / Distance Vector 최종 비용 비교'),
            for (var i = 0; i < ls.count; i++) Text('${nodeName(i)}: ${ls.last.distances[i] ?? '∞'} / ${dv.last.costs[ls.start][i] ?? '∞'}'),
          ]), const SizedBox(height: 16), PracticeExplanationCard(request: routingExplanationRequest(ls, dv, isLs, path))
        ])));
      });
  }
}
