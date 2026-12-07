import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/page_replacement.dart';
import 'package:study_ai_app/services/page_replacement_engine.dart';

void main() {
  const example = [1, 2, 3, 1, 4, 2, 5];
  test('수작업 예제의 알고리즘별 부재와 적중', () {
    const expected = {PageAlgorithm.fifo: [5, 2], PageAlgorithm.lru: [6, 1],
      PageAlgorithm.opt: [5, 2], PageAlgorithm.clock: [5, 2]};
    for (final entry in expected.entries) {
      final result = simulatePages(entry.key, example, 3);
      expect([result.faults, result.hits], entry.value);
      expect(result.faults + result.hits, example.length);
      expect(result.steps.first.before, [null, null, null]);
      expect(result.steps.first.after, [1, null, null]);
      expect(result.steps.first.fault, isTrue);
    }
  });

  test('FIFO 적중은 순서를 유지하고 LRU 적중은 최근 참조를 갱신한다', () {
    final fifo = simulatePages(PageAlgorithm.fifo, [1, 2, 1, 3], 2);
    final lru = simulatePages(PageAlgorithm.lru, [1, 2, 1, 3], 2);
    expect(fifo.steps.last.evicted, 1);
    expect(lru.steps.last.evicted, 2);
    expect(fifo.steps[2].changedFrame, isNull);
    expect(lru.steps.last.after, [1, 3]);
  });

  test('OPT에서 다시 사용하지 않는 동률 후보는 가장 작은 인덱스를 선택한다', () {
    final result = simulatePages(PageAlgorithm.opt, [1, 2, 3], 2);
    expect(result.steps.last.changedFrame, 0);
    expect(result.steps.last.evicted, 1);
  });

  test('CLOCK은 비트 초기화와 원형 순회, 적중 시 포인터 유지를 기록한다', () {
    final result = simulatePages(PageAlgorithm.clock, [1, 2, 1, 3], 2);
    expect(result.steps.first.bitsBefore, [0, 0]);
    expect(result.steps[2].pointerBefore, result.steps[2].pointerAfter);
    expect(result.steps.last.clockScan.map((s) => s.frame), [0, 1, 0]);
    expect(result.steps.last.clockScan.map((s) => [s.bitBefore, s.bitAfter]), [[1, 0], [1, 0], [0, 1]]);
    expect(result.steps.last.after, [3, 2]);
    expect(result.steps.last.bitsAfter, [1, 0]);
    expect(result.steps.last.pointerAfter, 1);
  });

  test('반복 참조, 프레임 하나 및 충분한 프레임과 불변 스냅샷', () {
    for (final algorithm in PageAlgorithm.values) {
      final repeated = simulatePages(algorithm, [7, 7, 7, 8], 1);
      expect([repeated.faults, repeated.hits], [2, 2]);
      expect(repeated.steps.first.after, [7]);
      expect(() => repeated.steps.first.after[0] = 8, throwsUnsupportedError);
      final spacious = simulatePages(algorithm, [1, 2, 1, 3], 5);
      expect([spacious.faults, spacious.hits], [3, 1]);
      expect(spacious.steps.first.after, [1, null, null, null, null]);
    }
  });

  test('잘못된 입력을 거부하고 쉼표와 공백을 허용한다', () {
    expect(parsePageReferences('1, 2  3,4'), [1, 2, 3, 4]);
    for (final text in ['', '-1', '1.2', 'a', '1,,2', '1,', List.filled(101, '1').join(' ')]) {
      expect(() => parsePageReferences(text), throwsFormatException);
    }
    expect(() => simulatePages(PageAlgorithm.fifo, [1], 0), throwsArgumentError);
    expect(() => simulatePages(PageAlgorithm.fifo, [1], 11), throwsArgumentError);
    expect(() => simulatePages(PageAlgorithm.fifo, [-1], 1), throwsArgumentError);
    expect(() => simulatePages(PageAlgorithm.fifo, [], 1), throwsArgumentError);
  });
}
