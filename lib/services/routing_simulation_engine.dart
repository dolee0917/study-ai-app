import '../models/shortest_path.dart';
import '../models/routing_simulation.dart';
import 'shortest_path_engine.dart';

DistanceVectorResult simulateDistanceVector(int count, List<GraphEdge> edges, {int maxRounds = 100}) {
  if (maxRounds < 1 || edges.any((e) => e.weight < 1 || e.weight > 99)) throw const FormatException('링크 비용은 1~99입니다.');
  simulateDijkstra(count, edges, 0, 0);
  var costs = List.generate(count, (i) => List<int?>.generate(count, (j) => i == j ? 0 : null));
  var hops = List.generate(count, (_) => List<int?>.filled(count, null));
  for (final e in edges) { costs[e.a][e.b] = e.weight; costs[e.b][e.a] = e.weight; hops[e.a][e.b] = e.b; hops[e.b][e.a] = e.a; }
  final rounds = <RoutingRound>[RoutingRound(0, costs, hops, [])];
  var converged = false;
  for (var round = 1; round <= maxRounds; round++) {
    final next = [for (final row in costs) [...row]], nextHops = [for (final row in hops) [...row]];
    final changes = <RoutingChange>[];
    for (var x = 0; x < count; x++) {
      for (var y = 0; y < count; y++) {
        if (x == y) continue;
        int? best = costs[x][y], bestHop = hops[x][y], bestLink, bestNeighbor;
        for (final e in edges) {
          if (e.a != x && e.b != x) continue;
          final v = e.a == x ? e.b : e.a;
          if (costs[v][y] == null) continue;
          final candidate = e.weight + costs[v][y]!;
          if (best == null || candidate < best || (candidate == best && (bestHop == null || v < bestHop))) {
            best = candidate; bestHop = v; bestLink = e.weight; bestNeighbor = costs[v][y];
          }
        }
        if (best != costs[x][y] || bestHop != hops[x][y]) {
          next[x][y] = best; nextHops[x][y] = bestHop;
          changes.add(RoutingChange(x, y, bestHop!, costs[x][y], best!, bestLink!, bestNeighbor!, hops[x][y], bestHop));
        }
      }
    }
    costs = next; hops = nextHops; rounds.add(RoutingRound(round, costs, hops, changes));
    if (changes.isEmpty) { converged = true; break; }
  }
  return DistanceVectorResult(rounds, converged);
}
List<int> routingPath(DistanceVectorResult result, int start, int destination) {
  final path = <int>[start];
  final visited = <int>{start};
  var current = start;
  while (current != destination) {
    final next = result.last.hops[current][destination];
    if (next == null || !visited.add(next)) return [];
    path.add(next); current = next;
  }
  return path;
}
