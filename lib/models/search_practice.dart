enum SearchAlgorithm { linear, binary }
class SearchStep {
  const SearchStep(this.low, this.mid, this.high, this.nextLow, this.nextHigh, this.comparisons, this.relation);
  final int low, mid, high, nextLow, nextHigh, comparisons, relation;
}
class SearchResult {
  SearchResult(this.algorithm, List<int> values, this.target, this.index, List<SearchStep> steps)
    : values = List.unmodifiable(values), steps = List.unmodifiable(steps);
  final SearchAlgorithm algorithm;
  final List<int> values;
  final int target, index;
  final List<SearchStep> steps;
}
