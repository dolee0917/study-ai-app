enum SortAlgorithm { bubble, selection, insertion }
class SortStep {
  SortStep(List<int?> values, {List<int> compared = const [], List<int> changed = const [], Set<int> fixed = const {}, this.key,
    this.sortedPrefix = 0, required this.comparisons, required this.swaps, required this.moves, required this.reason})
    : values = List.unmodifiable(values), compared = List.unmodifiable(compared), changed = List.unmodifiable(changed), fixed = Set.unmodifiable(fixed);
  final List<int?> values;
  final List<int> compared, changed;
  final Set<int> fixed;
  final int? key;
  final int sortedPrefix, comparisons, swaps, moves;
  final String reason;
}
class SortResult {
  SortResult(this.algorithm, List<int> original, List<SortStep> steps) : original = List.unmodifiable(original), steps = List.unmodifiable(steps);
  final SortAlgorithm algorithm;
  final List<int> original;
  final List<SortStep> steps;
  SortStep get last => steps.last;
}
