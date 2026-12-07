import '../models/cache_simulation.dart';
List<int> parseCacheBlocks(String input) {
  if (!RegExp(r'^\s*\d+(?:\s*(?:,\s*|\s+)\d+)*\s*$').hasMatch(input)) throw const FormatException('쉼표 또는 공백으로 구분된 블록 번호를 입력하세요.');
  final result = input.trim().split(RegExp(r'[,\s]+')).map(int.parse).toList();
  if (result.length > 100 || result.any((b) => b > 65535)) { throw const FormatException('블록은 0~65535, 참조는 최대 100개입니다.'); }
  return result;
}
CacheResult simulateCache(List<int> blocks, CacheMapping mapping, int count, {int ways = 2}) {
  if (blocks.isEmpty || blocks.length > 100 || blocks.any((b) => b < 0 || b > 65535) || ![2,4,8,16].contains(count) ||
      (mapping == CacheMapping.setAssociative && (![2,4].contains(ways) || ways > count || count % ways != 0))) {
    throw const FormatException('캐시 설정을 확인하세요.');
  }
  final effectiveWays = mapping == CacheMapping.direct ? 1 : mapping == CacheMapping.fullyAssociative ? count : ways;
  final sets = count ~/ effectiveWays;
  final entries = List<int?>.filled(count, null);
  final last = List<int>.filled(count, -1);
  final steps = <CacheStep>[];
  var hits = 0, misses = 0, replacements = 0;
  for (var time = 0; time < blocks.length; time++) {
    final block = blocks[time], set = block % sets;
    final start = set * effectiveWays;
    final candidates = [for (var i = start; i < start + effectiveWays; i++) i];
    final hitIndex = candidates.indexWhere((i) => entries[i] == block);
    final hit = hitIndex >= 0;
    var line = hit ? candidates[hitIndex] : candidates.first;
    if (!hit) {
      final empty = candidates.indexWhere((i) => entries[i] == null);
      if (empty >= 0) { line = candidates[empty]; } else {
        for (final i in candidates) { if (last[i] < last[line]) line = i; }
      }
    }
    final previous = entries[line];
    if (hit) { hits++; } else { misses++; if (previous != null) replacements++; entries[line] = block; }
    last[line] = time;
    final reason = hit ? 'Cache Hit · 블록 $block이 라인 $line에 있습니다.' : previous == null ? 'Cache Miss · 빈 라인 $line에 블록 $block을 적재합니다.' : 'Cache Miss · 라인 $line의 블록 $previous을 블록 $block으로 교체합니다.';
    steps.add(CacheStep(block: block, hit: hit, line: line, set: set, previous: previous, hits: hits, misses: misses,
      replacements: replacements, reason: reason, lines: [for (final value in entries) CacheLine(value, value == null ? null : value ~/ sets)]));
  }
  return CacheResult(mapping, count, effectiveWays, steps);
}
