enum PageAlgorithm { fifo, lru, opt, clock }

class ClockScan {
  ClockScan({required this.frame, required this.bitBefore, required this.bitAfter,
    required this.nextPointer, required this.selected});
  final int frame;
  final int bitBefore;
  final int bitAfter;
  final int nextPointer;
  final bool selected;
}

class PageStep {
  PageStep({required this.index, required this.page, required List<int?> before,
    required List<int?> after, required this.fault, required this.loaded,
    required this.evicted, required this.changedFrame, required this.reason,
    required this.faults, required this.hits, required List<int> bitsBefore,
    required List<int> bitsAfter, required this.pointerBefore, required this.pointerAfter,
    required List<ClockScan> clockScan})
      : before = List.unmodifiable(before), after = List.unmodifiable(after),
        bitsBefore = List.unmodifiable(bitsBefore), bitsAfter = List.unmodifiable(bitsAfter),
        clockScan = List.unmodifiable(clockScan);
  final int index, page, faults, hits;
  final List<int?> before, after;
  final bool fault;
  final int? loaded, evicted, changedFrame;
  final String reason;
  final List<int> bitsBefore, bitsAfter;
  final int pointerBefore, pointerAfter;
  final List<ClockScan> clockScan;
}

class PageResult {
  PageResult(this.algorithm, List<PageStep> steps) : steps = List.unmodifiable(steps);
  final PageAlgorithm algorithm;
  final List<PageStep> steps;
  int get faults => steps.isEmpty ? 0 : steps.last.faults;
  int get hits => steps.isEmpty ? 0 : steps.last.hits;
  double get faultRate => steps.isEmpty ? 0 : faults / steps.length;
  double get hitRate => steps.isEmpty ? 0 : hits / steps.length;
}
