import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/data_structure_practice.dart';
import 'package:study_ai_app/services/stack_practice_engine.dart';
import 'package:study_ai_app/services/queue_practice_engine.dart';
import 'package:study_ai_app/services/linked_list_practice_engine.dart';
import 'package:study_ai_app/services/bst_practice_engine.dart';

void main() {
  test('스택 LIFO, 실패 보존과 스냅샷', () {
    var s = createStack(3);
    expect(stackOperation(s, 'Pop').success, isFalse);
    for (final v in [10,20,30]) { s = stackOperation(s, 'Push', value: v).steps.last.state; }
    expect(s.values, [10,20,30]); expect(s.top, 2);
    expect(stackOperation(s, 'Peek').result, 30);
    expect(stackOperation(s, 'Push', value: 40).steps.last.state.values, [10,20,30]);
    final pop = stackOperation(s, 'Pop'); expect(pop.result, 30); expect(pop.steps.last.state.values, [10,20]);
    expect(() => s.values.add(9), throwsUnsupportedError);
  });
  test('선형 큐와 원형 큐 공간 재사용', () {
    for (final mode in QueueMode.values) {
      var q = createQueue(3, mode);
      expect(queueOperation(q, 'Peek').success, isFalse);
      for (final v in [10,20,30]) { q = queueOperation(q, 'Enqueue', value: v).steps.last.state; }
      expect(q.count, 3); expect(queueOperation(q, 'Enqueue', value: 40).success, isFalse);
      final d = queueOperation(q, 'Dequeue'); expect(d.result, 10); q = d.steps.last.state;
      final insert = queueOperation(q, 'Enqueue', value: 40);
      expect(insert.success, mode == QueueMode.circular);
      expect(insert.steps.last.state.logical, mode == QueueMode.circular ? [20,30,40] : [20,30]);
      expect(() => q.slots[0] = 9, throwsUnsupportedError);
    }
  });
  test('연결 리스트 삽입 삭제 탐색과 노드 식별자', () {
    var s = LinkedState([], 0);
    for (final v in [10,20,30]) { s = linkedOperation(s, '뒤 삽입', value: v).steps.last.state; }
    final old = s;
    s = linkedOperation(s, '인덱스 삽입', value: 15, index: 1).steps.last.state;
    expect(s.nodes.map((n) => n.value), [10,15,20,30]); expect(old.nodes.map((n) => n.value), [10,20,30]);
    expect(s.nodes.first.nextNodeId, s.nodes[1].id);
    expect(s.nodes.last.nextNodeId, isNull);
    expect(old.nodes.first.nextNodeId, old.nodes[1].id);
    s = linkedOperation(s, '인덱스 삭제', index: 2).steps.last.state;
    final found = linkedOperation(s, '값 탐색', value: 30);
    expect(found.result, 2); expect(found.steps.where((e) => e.reason.contains('노드를 확인')).length, 3);
    expect(linkedOperation(s, '인덱스 삭제', index: 9).success, isFalse);
    expect(linkedOperation(s, '값 탐색', value: 99).result, -1);
    s = linkedOperation(s, '앞 삽입', value: 10).steps.last.state;
    expect(s.nodes.map((n) => n.value), [10,10,15,30]);
    expect(s.nodes.map((n) => n.id).toSet().length, 4);
    expect(linkedOperation(s, '값 탐색', value: 10).result, 0);
    s = linkedOperation(s, '인덱스 삭제', index: 0).steps.last.state;
    s = linkedOperation(s, '인덱스 삭제', index: 2).steps.last.state;
    expect(s.nodes.map((n) => n.value), [10,15]);
  });
  test('BST 기준 순회, 중복과 세 삭제 유형', () {
    var t = const TreeState(null, 0);
    for (final v in [50,30,70,20,40,60,80]) { t = treeOperation(t, '삽입', value: v).steps.last.state; }
    expect(traverseTree(t.root, '전위 순회'), [50,30,20,40,70,60,80]);
    expect(traverseTree(t.root, '중위 순회'), [20,30,40,50,60,70,80]);
    expect(traverseTree(t.root, '후위 순회'), [20,40,30,60,80,70,50]);
    expect(treeOperation(t, '삽입', value: 50).success, isFalse);
    final old = t; t = treeOperation(t, '삭제', value: 50).steps.last.state;
    expect(t.root!.value, 60); expect(old.root!.value, 50);
    expect(traverseTree(t.root, '중위 순회'), [20,30,40,60,70,80]);
    t = treeOperation(t, '삭제', value: 20).steps.last.state;
    t = treeOperation(t, '삭제', value: 30).steps.last.state;
    expect(traverseTree(t.root, '중위 순회'), [40,60,70,80]);
    expect(treeOperation(t, '탐색', value: 99).success, isFalse);
    var skewed = const TreeState(null, 0);
    for (var i = 0; i < 15; i++) { skewed = treeOperation(skewed, '삽입', value: i).steps.last.state; }
    expect(treeOperation(skewed, '삽입', value: 15).success, isFalse);
    expect(traverseTree(skewed.root, '중위 순회'), List.generate(15, (i) => i));
    expect(() => treeOperation(skewed, '삽입', value: 1000), throwsFormatException);
  });
}
