class StructureStep<T> {
  const StructureStep(this.state, this.operation, this.reason, {this.active, this.value, this.path = const [], this.traversal = const []});
  final T state;
  final String operation, reason;
  final int? active, value;
  final List<int> path, traversal;
}
class StructureOperation<T> {
  StructureOperation(this.success, List<StructureStep<T>> steps, {this.result}) : steps = List.unmodifiable(steps);
  final bool success;
  final List<StructureStep<T>> steps;
  final int? result;
}
void validateStructureValue(int value) {
  if (value < -999 || value > 999) throw const FormatException('데이터는 -999~999 정수여야 합니다.');
}
class StackState {
  StackState(this.capacity, List<int> values) : values = List.unmodifiable(values);
  final int capacity;
  final List<int> values;
  int get top => values.length - 1;
}
enum QueueMode { linear, circular }
class QueueState {
  QueueState(this.capacity, this.mode, List<int?> slots, this.front, this.rear, this.count) : slots = List.unmodifiable(slots);
  final int capacity, front, rear, count;
  final QueueMode mode;
  final List<int?> slots;
  List<int> get logical => [for (var i = 0; i < count; i++) slots[mode == QueueMode.circular ? (front + i) % capacity : front + i]!];
}
class ListNode {
  const ListNode(this.id, this.value, {this.nextNodeId});
  final int id, value;
  final int? nextNodeId;
}
class LinkedState {
  LinkedState(List<ListNode> nodes, this.nextId) : nodes = List.unmodifiable([
    for (var i = 0; i < nodes.length; i++) ListNode(nodes[i].id, nodes[i].value,
      nextNodeId: i + 1 < nodes.length ? nodes[i + 1].id : null),
  ]);
  final List<ListNode> nodes;
  final int nextId;
}
class TreeNode {
  const TreeNode(this.value, {this.left, this.right});
  final int value;
  final TreeNode? left, right;
}
class TreeState {
  const TreeState(this.root, this.count);
  final TreeNode? root;
  final int count;
}
