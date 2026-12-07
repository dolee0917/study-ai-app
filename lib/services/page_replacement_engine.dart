import '../models/page_replacement.dart';

List<int> parsePageReferences(String input) {
  final text = input.trim();
  if (text.isEmpty) throw const FormatException('페이지 참조열을 입력하세요.');
  if (!RegExp(r'^\d+(?:(?:\s*,\s*|\s+)\d+)*$').hasMatch(text)) {
    throw const FormatException('쉼표 또는 공백으로 구분된 음이 아닌 정수를 입력하세요.');
  }
  final tokens = text.split(RegExp(r'\s*,\s*|\s+'));
  if (tokens.length > 100) throw const FormatException('페이지 참조는 최대 100개입니다.');
  return tokens.map((token) {
    final value = int.tryParse(token);
    if (value == null || value < 0) throw const FormatException('정수 범위를 확인하세요.');
    return value;
  }).toList(growable: false);
}

PageResult simulatePages(PageAlgorithm algorithm, List<int> references, int frameCount) {
  if (frameCount < 1 || frameCount > 10) throw ArgumentError('프레임 수는 1~10개여야 합니다.');
  if (references.isEmpty || references.length > 100 || references.any((p) => p < 0)) {
    throw ArgumentError('페이지 참조열은 음이 아닌 정수 1~100개여야 합니다.');
  }
  final frames = List<int?>.filled(frameCount, null);
  final bits = List<int>.filled(frameCount, 0);
  final loadedAt = List<int>.filled(frameCount, -1);
  final lastUsed = List<int>.filled(frameCount, -1);
  final steps = <PageStep>[];
  var pointer = 0, faults = 0, hits = 0;
  for (var i = 0; i < references.length; i++) {
    final page = references[i];
    final before = List<int?>.from(frames);
    final bitsBefore = List<int>.from(bits);
    final pointerBefore = pointer;
    final scans = <ClockScan>[];
    final hitIndex = frames.indexOf(page);
    int? loaded, evicted, changed;
    late String reason;
    if (hitIndex >= 0) {
      hits++;
      lastUsed[hitIndex] = i;
      if (algorithm == PageAlgorithm.clock) bits[hitIndex] = 1;
      reason = '페이지 $page가 프레임 ${hitIndex + 1}에 있어 적중했습니다.';
    } else {
      faults++;
      var target = frames.indexOf(null);
      if (algorithm == PageAlgorithm.clock) {
        while (true) {
          final current = pointer;
          final bit = bits[current];
          if (frames[current] == null || bit == 0) {
            target = current;
            pointer = (current + 1) % frameCount;
            scans.add(ClockScan(frame: current, bitBefore: bit, bitAfter: 1,
              nextPointer: pointer, selected: true));
            break;
          }
          bits[current] = 0;
          pointer = (current + 1) % frameCount;
          scans.add(ClockScan(frame: current, bitBefore: bit, bitAfter: 0,
            nextPointer: pointer, selected: false));
        }
      } else if (target < 0) {
        target = 0;
        if (algorithm == PageAlgorithm.fifo || algorithm == PageAlgorithm.lru) {
          final order = algorithm == PageAlgorithm.fifo ? loadedAt : lastUsed;
          for (var f = 1; f < frameCount; f++) {
            if (order[f] < order[target]) target = f;
          }
        } else {
          var furthest = -1;
          for (var f = 0; f < frameCount; f++) {
            var next = references.indexOf(frames[f]!, i + 1);
            if (next == -1) next = references.length;
            if (next > furthest) { furthest = next; target = f; }
          }
        }
      }
      evicted = frames[target];
      loaded = page;
      changed = target;
      frames[target] = page;
      loadedAt[target] = i;
      lastUsed[target] = i;
      if (algorithm == PageAlgorithm.clock) bits[target] = 1;
      final rule = switch (algorithm) {
        PageAlgorithm.fifo => '가장 먼저 적재된',
        PageAlgorithm.lru => '가장 오래 참조되지 않은',
        PageAlgorithm.opt => '가장 늦게 다시 참조되는',
        PageAlgorithm.clock => '참조 비트가 0인',
      };
      reason = evicted == null ? '빈 프레임 ${target + 1}에 페이지 $page를 적재했습니다.'
          : '$rule 페이지 $evicted를 페이지 $page로 교체했습니다.';
    }
    steps.add(PageStep(index: i, page: page, before: before, after: frames,
      fault: hitIndex < 0, loaded: loaded, evicted: evicted, changedFrame: changed,
      reason: reason, faults: faults, hits: hits, bitsBefore: bitsBefore, bitsAfter: bits,
      pointerBefore: pointerBefore, pointerAfter: pointer, clockScan: scans));
  }
  return PageResult(algorithm, steps);
}
