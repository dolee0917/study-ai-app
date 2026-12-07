import '../models/search_practice.dart';
SearchResult simulateSearch(List<int> values, int target, SearchAlgorithm algorithm) {
  if (values.isEmpty || values.length > 30 || values.any((v) => v < -999 || v > 999) || target < -999 || target > 999) throw const FormatException('탐색 입력 범위를 확인하세요.');
  if (algorithm == SearchAlgorithm.binary && List.generate(values.length - 1, (i) => values[i] <= values[i+1]).contains(false)) throw const FormatException('이진 탐색에는 오름차순 배열이 필요합니다.');
  var low = 0, high = values.length - 1, found = -1;
  final steps = <SearchStep>[];
  while (low <= high) {
    final mid = algorithm == SearchAlgorithm.linear ? low : low + (high - low) ~/ 2;
    final relation = values[mid].compareTo(target);
    var nextLow = low, nextHigh = high;
    if (relation == 0) { found = mid; } else if (algorithm == SearchAlgorithm.linear || relation < 0) { nextLow = mid + 1; } else { nextHigh = mid - 1; }
    steps.add(SearchStep(low, mid, high, nextLow, nextHigh, steps.length + 1, relation));
    if (found >= 0) break;
    low = nextLow; high = nextHigh;
  }
  return SearchResult(algorithm, values, target, found, steps);
}
