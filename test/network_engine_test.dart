import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/subnetting.dart';
import 'package:study_ai_app/models/shortest_path.dart';
import 'package:study_ai_app/services/subnetting_engine.dart';
import 'package:study_ai_app/services/crc_simulation_engine.dart';
import 'package:study_ai_app/services/shortest_path_engine.dart';
import 'package:study_ai_app/services/routing_simulation_engine.dart';

void main() {
  test('서브넷 예제와 프리픽스 경계', () {
    final r = calculateSubnet('192.168.1.100', 26);
    expect(ipv4String(r.mask), '255.255.255.192'); expect(ipv4String(r.network), '192.168.1.64');
    expect(ipv4String(r.broadcast!), '192.168.1.127'); expect(ipv4String(r.firstHost!), '192.168.1.65');
    expect(ipv4String(r.lastHost!), '192.168.1.126'); expect(r.total, BigInt.from(64)); expect(r.hosts, BigInt.from(62));
    expect(calculateSubnet('255.255.255.255', 0).total, BigInt.parse('4294967296'));
    expect(ipv4String(calculateSubnet('192.168.1.100', 24).network), '192.168.1.0');
    expect(ipv4String(calculateSubnet('192.168.1.100', 16).network), '192.168.0.0');
    expect(calculateSubnet('10.0.0.1', 30).hosts, BigInt.two);
    expect(calculateSubnet('10.0.0.1', 31).hosts, BigInt.two);
    expect(calculateSubnet('10.0.0.1', 31).broadcast, isNull);
    expect(calculateSubnet('10.0.0.1', 32).hosts, BigInt.one);
    expect(() => calculateSubnet('256.0.0.1', 24), throwsFormatException);
    expect(() => calculateSubnet('1.2.3', 24), throwsFormatException);
    expect(() => calculateSubnet('1.2.3.4', 33), throwsFormatException);
  });
  test('CRC 예제와 모든 단일 비트 오류', () {
    final r = generateCrc('1101011011', '10011');
    expect(r.remainder, '1110'); expect(r.codeword, '11010110111110');
    expect(divideCrc(r.codeword, r.polynomial).$1, '0000');
    for (var i = 0; i < r.codeword.length; i++) {
      final bits = r.codeword.split(''); bits[i] = bits[i] == '0' ? '1' : '0';
      expect(divideCrc(bits.join(), r.polynomial).$1, isNot('0000'));
    }
    final leading = generateCrc('0001', '1011');
    expect(divideCrc(leading.codeword, '1011').$1, '000');
    final modified = r.codeword.split('');
    for (final i in [1, 3]) { modified[i] = modified[i] == '0' ? '1' : '0'; }
    expect(divideCrc(modified.join(), r.polynomial).$1, hasLength(4));
    expect(() => generateCrc('101', '1010'), throwsFormatException);
    expect(r.steps.first.before, '11010110110000');
  });
  test('동기식 거리 벡터와 Link State 예제', () {
    const edges = [GraphEdge(0,1,2),GraphEdge(0,2,5),GraphEdge(1,2,1),GraphEdge(1,3,6),GraphEdge(2,3,2)];
    final dv = simulateDistanceVector(4, edges);
    final ls = simulateDijkstra(4, edges, 0, 3);
    expect(dv.converged, isTrue);
    expect(dv.last.costs[0], [0,2,3,5]); expect(dv.last.hops[0], [null,1,1,1]);
    expect(dv.last.costs[0], ls.last.distances);
    expect(routingPath(dv, 0, 3), [0,1,2,3]);
    expect(dv.rounds[1].costs[0][3], 7);
    expect(() => dv.rounds.first.costs[0][0] = 9, throwsUnsupportedError);
    final missing = simulateDistanceVector(3, [const GraphEdge(0,1,1)]);
    expect(missing.last.costs[0][2], isNull);
    expect(routingPath(missing, 0, 2), isEmpty);
    expect(() => simulateDistanceVector(2, [const GraphEdge(0,1,0)]), throwsFormatException);
    final tie = simulateDistanceVector(4, [const GraphEdge(0,1,1), const GraphEdge(0,2,1), const GraphEdge(1,3,1), const GraphEdge(2,3,1)]);
    expect(tie.last.hops[0][3], 1);
    final changed = simulateDistanceVector(4, [const GraphEdge(0,1,9), const GraphEdge(0,2,1), const GraphEdge(1,3,1), const GraphEdge(2,3,1)]);
    expect(changed.last.hops[0][3], 2);
    expect(simulateDistanceVector(4, edges, maxRounds: 1).converged, isFalse);
  });
  test('여러 연결 및 미연결 그래프에서 두 라우팅 결과와 경로를 비교한다', () {
    final random = Random(42);
    for (var caseIndex = 0; caseIndex < 30; caseIndex++) {
      final count = 2 + random.nextInt(7);
      final edges = <GraphEdge>[];
      for (var a = 0; a < count; a++) {
        for (var b = a + 1; b < count; b++) {
          if (random.nextBool()) edges.add(GraphEdge(a, b, 1 + random.nextInt(20)));
        }
      }
      final dv = simulateDistanceVector(count, edges);
      expect(dv.converged, isTrue);
      for (var source = 0; source < count; source++) {
        final ls = simulateDijkstra(count, edges, source, source);
        expect(dv.last.costs[source], ls.last.distances);
        for (var destination = 0; destination < count; destination++) {
          final path = routingPath(dv, source, destination);
          if (ls.last.distances[destination] == null) { expect(path, isEmpty); continue; }
          var cost = 0;
          for (var i = 0; i + 1 < path.length; i++) {
            cost += edges.firstWhere((e) => (e.a == path[i] && e.b == path[i+1]) || (e.b == path[i] && e.a == path[i+1])).weight;
          }
          expect(cost, ls.last.distances[destination]);
        }
      }
    }
  });
}
