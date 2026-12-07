import '../models/sorting_practice.dart';

SortResult simulateSort(List<int> input, SortAlgorithm algorithm) {
  if (input.isEmpty || input.length > 20 || input.any((e) => e < -999 || e > 999)) throw const FormatException('정렬 입력 범위를 확인하세요.');
  final a = input.map<int?>((v) => v).toList();
  final fixed = <int>{};
  final steps = <SortStep>[];
  var comparisons = 0, swaps = 0, moves = 0;
  void save(String reason, {List<int> compare = const [], List<int> changed = const [], int? key, int prefix = 0}) {
    steps.add(SortStep(a, reason: reason, compared: compare, changed: changed, key: key, sortedPrefix: prefix,
      fixed: fixed, comparisons: comparisons, swaps: swaps, moves: moves));
  }
  void swap(int i, int j) { final v = a[i]; a[i] = a[j]; a[j] = v; swaps++; }
  if (algorithm == SortAlgorithm.bubble) {
    for (var end = a.length - 1; end > 0; end--) {
      var changed = false;
      for (var i = 0; i < end; i++) {
        comparisons++;
        save('${a[i]}와 ${a[i+1]}을 비교합니다.', compare: [i, i+1]);
        if (a[i]! > a[i+1]!) { swap(i, i+1); changed = true; save('앞 원소가 커서 두 위치를 교환합니다.', changed: [i,i+1]); }
      }
      fixed.add(end);
      if (!changed) { fixed.addAll(List.generate(end + 1, (i) => i)); save('교환이 없어 정렬을 조기 종료합니다.'); break; }
      save('이번 순회의 마지막 위치를 확정합니다.');
    }
  } else if (algorithm == SortAlgorithm.selection) {
    for (var i = 0; i < a.length - 1; i++) {
      var min = i;
      for (var j = i + 1; j < a.length; j++) {
        comparisons++; save('${a[min]}와 ${a[j]}을 비교해 최솟값을 찾습니다.', compare: [min,j]);
        if (a[j]! < a[min]!) min = j;
      }
      if (min != i) { swap(i,min); save('최솟값을 현재 위치와 교환합니다.', changed: [i,min]); }
      fixed.add(i); save('현재 위치를 확정합니다.');
    }
  } else {
    for (var i = 1; i < a.length; i++) {
      final key = a[i]!;
      a[i] = null;
      var j = i - 1;
      save('key $key를 보관하고 삽입 위치를 찾습니다.', key: key, prefix: i);
      while (j >= 0) {
        comparisons++; save('${a[j]}와 key $key를 비교합니다.', compare: [j], key: key, prefix: i);
        if (a[j]! <= key) break;
        a[j+1] = a[j]; a[j] = null; moves++;
        save('더 큰 원소를 오른쪽으로 이동합니다.', changed: [j,j+1], key: key, prefix: i); j--;
      }
      a[j+1] = key; save('key $key를 빈 위치에 삽입합니다.', changed: [j+1], prefix: i+1);
    }
  }
  fixed.addAll(List.generate(a.length, (i) => i));
  save('정렬이 완료되었습니다.');
  return SortResult(algorithm, input, steps);
}
