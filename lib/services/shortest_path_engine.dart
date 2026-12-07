import '../models/shortest_path.dart';
PathResult simulateDijkstra(int count, List<GraphEdge> edges, int start, int destination) {
  if (count < 2 || count > 8 || start < 0 || start >= count || destination < 0 || destination >= count) throw const FormatException('노드 설정을 확인하세요.');
  final seen = <String>{};
  for (final e in edges) {
    if (e.a < 0 || e.b < 0 || e.a >= count || e.b >= count || e.a == e.b || e.weight < 0 || e.weight > 99) throw const FormatException('간선과 가중치를 확인하세요.');
    final key = e.a < e.b ? '${e.a}-${e.b}' : '${e.b}-${e.a}';
    if (!seen.add(key)) throw const FormatException('중복 간선은 허용되지 않습니다.');
  }
  final distances = List<int?>.filled(count, null), previous = List<int?>.filled(count, null);
  final settled = <int>{};
  final steps = <PathStep>[];
  distances[start] = 0;
  while (true) {
    int? current;
    for (var i = 0; i < count; i++) {
      if (!settled.contains(i) && distances[i] != null && (current == null || distances[i]! < distances[current]!)) current = i;
    }
    if (current == null) break;
    settled.add(current);
    steps.add(PathStep(current: current, distances: distances, previous: previous, settled: settled,
      reason: '${nodeName(current)}의 최단 거리 ${distances[current]}을 확정합니다.'));
    final adjacent = edges.where((e) => e.a == current || e.b == current).toList()
      ..sort((x,y) => (x.a == current ? x.b : x.a).compareTo(y.a == current ? y.b : y.a));
    for (final edge in adjacent) {
      final next = edge.a == current ? edge.b : edge.a;
      if (settled.contains(next)) continue;
      final candidate = distances[current]! + edge.weight;
      final update = distances[next] == null || candidate < distances[next]!;
      if (update) { distances[next] = candidate; previous[next] = current; }
      steps.add(PathStep(current: current, edge: edge, updated: update ? next : null, distances: distances,
        previous: previous, settled: settled, reason: '${nodeName(current)} → ${nodeName(next)}: 후보 거리 $candidate, ${update ? '거리 갱신' : '기존 거리 유지'}'));
    }
  }
  final path = <int>[];
  if (distances[destination] != null) {
    int? node = destination;
    while (node != null) { path.insert(0, node); node = previous[node]; }
  }
  return PathResult(count, start, destination, edges, steps, path);
}
