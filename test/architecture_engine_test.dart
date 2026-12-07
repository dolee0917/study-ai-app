import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/cache_simulation.dart';
import 'package:study_ai_app/services/cache_simulation_engine.dart';
import 'package:study_ai_app/services/instruction_pipeline_engine.dart';
import 'package:study_ai_app/services/number_conversion_engine.dart';

void main() {
  test('진법 변환과 범위 및 입력 검증', () {
    final r = convertNumber('13', 10, 2);
    expect([r.inBase(2),r.inBase(8),r.inBase(10),r.inBase(16)], ['1101','15','13','D']);
    expect(r.divisions.map((s) => s.remainder), [1,0,1,1]);
    expect(convertNumber('0', 10, 2).inBase(2), '0');
    expect(convertNumber('ff', 16, 10).value, BigInt.from(255));
    expect(convertNumber('FFFFFFFF', 16, 2).value, BigInt.from(4294967295));
    expect(convertNumber('13', 10, 10).inBase(10), '13');
    expect(() => convertNumber('2', 2, 10), throwsFormatException);
    expect(() => convertNumber('4294967296', 10, 2), throwsFormatException);
  });
  test('직접 사상 기본 예제 및 불변 스냅샷', () {
    final r = simulateCache([0,1,2,3,4,0,1,4], CacheMapping.direct, 4);
    expect(r.hits, 1); expect(r.misses, 7); expect(r.replacements, 3); expect(r.hitRate, .125);
    expect(r.steps.first.lines.first.block, 0);
    expect(r.steps[4].previous, 0);
    expect(() => r.steps.first.lines[0] = const CacheLine(1,0), throwsUnsupportedError);
    expect(() => parseCacheBlocks('-1'), throwsFormatException);
  });
  test('완전 연관 및 집합 연관 LRU 교체', () {
    final fully = simulateCache([0,1,0,2], CacheMapping.fullyAssociative, 2);
    expect(fully.steps.last.previous, 1);
    final set = simulateCache([0,2,0,4], CacheMapping.setAssociative, 4, ways: 2);
    expect(set.steps.last.previous, 2);
    expect(set.steps.last.set, 0);
  });
  test('파이프라인 사이클과 스냅샷', () {
    expect(simulatePipeline(1, 1).pipelineCycles, 5);
    final r = simulatePipeline(4, 1);
    expect(r.nonPipelineCycles, 20); expect(r.pipelineCycles, 8);
    expect(r.speedup, 2.5); expect(r.cpi, 2);
    expect(r.steps[4].stages, {'IF': null, 'ID':'I4', 'EX':'I3', 'MEM':'I2', 'WB':'I1'});
    expect(r.steps.last.completed.length, 4);
    expect(simulatePipeline(20, 3).pipelineCycles, 24);
    expect(simulatePipeline(20, 3).pipelineTime, 72);
    expect(() => simulatePipeline(0, 1), throwsFormatException);
  });
}
