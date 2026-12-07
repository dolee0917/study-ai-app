import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/sorting_practice.dart';
import 'package:study_ai_app/models/search_practice.dart';
import 'package:study_ai_app/models/shortest_path.dart';
import 'package:study_ai_app/services/sorting_engine.dart';
import 'package:study_ai_app/services/search_engine.dart';
import 'package:study_ai_app/services/shortest_path_engine.dart';
import 'package:study_ai_app/services/algorithm_input.dart';

void main() {
  test('세 정렬의 기본, 역순, 음수 및 중복', () {
    for (final a in SortAlgorithm.values) {
      for (final values in [[5,3,8,1,4], [4,3,2,1], [-1,0,-1,2], [3]]) {
        final expected = [...values]..sort();
        final r = simulateSort(values, a);
        expect(r.last.values, expected);
        expect(() => r.steps.first.values[0] = 10, throwsUnsupportedError);
      }
    }
    expect(simulateSort([1,2,3], SortAlgorithm.bubble).last.comparisons, 2);
    expect(simulateSort([1,2,3], SortAlgorithm.selection).last.swaps, 0);
    final insertion = simulateSort([2,1], SortAlgorithm.insertion);
    expect(insertion.last.moves, 1);
    expect(insertion.steps.any((s) => s.key == 1 && s.values.contains(null)), isTrue);
    expect(parseAlgorithmArray('-1, 0 5', 20), [-1,0,5]);
  });
  test('탐색 기준 예제, 실패, 중복, 정렬 오류', () {
    final values = [2,5,8,12,17,21,30];
    final linear = simulateSearch(values, 17, SearchAlgorithm.linear);
    final binary = simulateSearch(values, 17, SearchAlgorithm.binary);
    expect(linear.index, 4); expect(linear.steps.length, 5);
    expect(binary.index, 4); expect(binary.steps.map((s) => values[s.mid]), [12,21,17]);
    expect(simulateSearch(values, 2, SearchAlgorithm.binary).index, 0);
    expect(simulateSearch(values, 30, SearchAlgorithm.binary).index, 6);
    expect(simulateSearch(values, 10, SearchAlgorithm.binary).index, -1);
    expect(simulateSearch([1,1,1], 1, SearchAlgorithm.linear).index, 0);
    expect(() => simulateSearch([2,1], 1, SearchAlgorithm.binary), throwsFormatException);
  });
  test('다익스트라 기본 거리, 동률, 미연결과 0 가중치', () {
    const edges = [GraphEdge(0,1,4), GraphEdge(0,2,2), GraphEdge(1,2,1), GraphEdge(1,3,5), GraphEdge(2,4,10), GraphEdge(3,4,2)];
    final r = simulateDijkstra(5, edges, 0, 4);
    expect(r.path, [0,2,1,3,4]); expect(r.last.distances, [0,3,2,8,10]);
    expect(() => r.steps.first.distances[0] = 4, throwsUnsupportedError);
    final missing = simulateDijkstra(3, [const GraphEdge(0,1,0)], 0, 2);
    expect(missing.path, isEmpty); expect(missing.last.distances, [0,0,null]);
    expect(simulateDijkstra(2, [], 0, 0).path, [0]);
    final tied = simulateDijkstra(3, [const GraphEdge(0,2,1), const GraphEdge(0,1,1)], 0, 2);
    expect(tied.steps.where((s) => s.edge == null).map((s) => s.current), [0,1,2]);
    expect(() => simulateDijkstra(2, [const GraphEdge(0,1,-1)], 0, 1), throwsFormatException);
  });
}
