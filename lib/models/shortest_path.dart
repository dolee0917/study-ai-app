class GraphEdge {
  const GraphEdge(this.a, this.b, this.weight);
  final int a, b, weight;
}
class PathStep {
  PathStep({required this.current, this.edge, this.updated, required List<int?> distances, required List<int?> previous,
    required Set<int> settled, required this.reason}) : distances = List.unmodifiable(distances), previous = List.unmodifiable(previous), settled = Set.unmodifiable(settled);
  final int current;
  final GraphEdge? edge;
  final int? updated;
  final List<int?> distances, previous;
  final Set<int> settled;
  final String reason;
}
class PathResult {
  PathResult(this.count, this.start, this.destination, List<GraphEdge> edges, List<PathStep> steps, List<int> path)
      : edges = List.unmodifiable(edges), steps = List.unmodifiable(steps), path = List.unmodifiable(path);
  final int count, start, destination;
  final List<GraphEdge> edges;
  final List<PathStep> steps;
  final List<int> path;
  PathStep get last => steps.last;
}
String nodeName(int index) => String.fromCharCode(65 + index);
