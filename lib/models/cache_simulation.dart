enum CacheMapping { direct, fullyAssociative, setAssociative }
class CacheLine {
  const CacheLine(this.block, this.tag);
  final int? block, tag;
  bool get valid => block != null;
}
class CacheStep {
  CacheStep({required this.block, required this.hit, required this.line, required this.set,
    required this.previous, required this.hits, required this.misses, required this.replacements,
    required this.reason, required List<CacheLine> lines}) : lines = List.unmodifiable(lines);
  final int block, line, set, hits, misses, replacements;
  final bool hit;
  final int? previous;
  final String reason;
  final List<CacheLine> lines;
}
class CacheResult {
  CacheResult(this.mapping, this.lineCount, this.ways, List<CacheStep> steps) : steps = List.unmodifiable(steps);
  final CacheMapping mapping;
  final int lineCount, ways;
  final List<CacheStep> steps;
  int get hits => steps.last.hits;
  int get misses => steps.last.misses;
  int get replacements => steps.last.replacements;
  double get hitRate => hits / steps.length;
}
