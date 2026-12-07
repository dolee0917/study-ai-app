import '../models/data_structure_practice.dart';
List<int> traverseTree(TreeNode? root, String order) {
  if (!['전위 순회','중위 순회','후위 순회'].contains(order)) throw const FormatException('순회 종류를 확인하세요.');
  final result = <int>[];
  void visit(TreeNode? n) { if (n == null) return; if (order == '전위 순회') result.add(n.value); visit(n.left); if (order == '중위 순회') result.add(n.value); visit(n.right); if (order == '후위 순회') result.add(n.value); }
  visit(root); return result;
}
StructureOperation<TreeState> treeOperation(TreeState state, String action, {int? value}) {
  if (!['삽입','탐색','삭제','전위 순회','중위 순회','후위 순회'].contains(action)) throw const FormatException('지원하지 않는 연산입니다.');
  final steps = <StructureStep<TreeState>>[StructureStep(state, action, '연산 전 트리 상태입니다.')];
  if (action.endsWith('순회')) {
    final values = <int>[];
    void walk(TreeNode? node, List<int> parentPath) {
      if (node == null) return;
      final path = [...parentPath, node.value];
      void record(String reason) => steps.add(StructureStep(state, action, reason, active: node.value, path: List.unmodifiable(path), traversal: List.unmodifiable(values)));
      void visit() { values.add(node.value); record('${node.value} 방문 · 순서 ${values.length}'); }
      record('${node.value}에 도착했습니다.');
      if (action == '전위 순회') visit();
      if (node.left != null) { walk(node.left, path); record('${node.value}로 돌아왔습니다.'); }
      if (action == '중위 순회') visit();
      if (node.right != null) { walk(node.right, path); record('${node.value}로 돌아왔습니다.'); }
      if (action == '후위 순회') visit();
    }
    walk(state.root, const []);
    steps.add(StructureStep(state, action, values.isEmpty ? '빈 트리입니다.' : '순회 완료: ${values.join(' → ')}', traversal: List.unmodifiable(values)));
    return StructureOperation(true, steps);
  }
  if (value == null) throw const FormatException('정수를 입력하세요.');
  validateStructureValue(value);
  var found = state.root;
  final path = <int>[];
  while (found != null) {
    path.add(found.value);
    steps.add(StructureStep(state, action, '${found.value}와 $value를 비교합니다.', active: found.value, path: List.unmodifiable(path)));
    if (value == found.value) break;
    found = value < found.value ? found.left : found.right;
  }
  if (action == '탐색') { steps.add(StructureStep(state, action, found == null ? '$value를 찾지 못했습니다.' : '$value를 찾았습니다.', active: found?.value, path: List.unmodifiable(path))); return StructureOperation(found != null, steps, result: found?.value); }
  if (action == '삽입' && (found != null || state.count >= 15)) { steps.add(StructureStep(state, action, found != null ? '중복값은 삽입할 수 없습니다.' : '최대 노드 수는 15개입니다.', path: List.unmodifiable(path))); return StructureOperation(false, steps); }
  if (action == '삭제' && found == null) { steps.add(StructureStep(state, action, '삭제할 값이 없어 상태를 유지합니다.', path: List.unmodifiable(path))); return StructureOperation(false, steps); }
  int? successorValue;
  if (action == '삭제' && found != null && found.left != null && found.right != null) {
    var successor = found.right!;
    path.add(successor.value);
    steps.add(StructureStep(state, action, '오른쪽 서브트리에서 중위 후속자를 찾습니다.', active: successor.value, path: List.unmodifiable(path)));
    while (successor.left != null) { successor = successor.left!; path.add(successor.value); steps.add(StructureStep(state, action, '왼쪽 자식 ${successor.value}을 확인합니다.', active: successor.value, path: List.unmodifiable(path))); }
    successorValue = successor.value;
  }
  TreeNode insert(TreeNode? n) => n == null ? TreeNode(value) : value < n.value ? TreeNode(n.value, left: insert(n.left), right: n.right) : TreeNode(n.value, left: n.left, right: insert(n.right));
  TreeNode? remove(TreeNode? n, int target) {
    if (n == null) return null;
    if (target < n.value) return TreeNode(n.value, left: remove(n.left, target), right: n.right);
    if (target > n.value) return TreeNode(n.value, left: n.left, right: remove(n.right, target));
    if (n.left == null) return n.right;
    if (n.right == null) return n.left;
    var successor = n.right!;
    while (successor.left != null) { successor = successor.left!; }
    return TreeNode(successor.value, left: n.left, right: remove(n.right, successor.value));
  }
  final next = TreeState(action == '삽입' ? insert(state.root) : remove(state.root, value), state.count + (action == '삽입' ? 1 : -1));
  if (action == '삽입') path.add(value);
  steps.add(StructureStep(next, action, action == '삽입' ? '$value를 비교 결과에 맞는 빈 위치에 삽입합니다.' : successorValue != null ? '$value를 삭제하고 중위 후속자 $successorValue로 대체합니다.' : '$value를 삭제하고 남은 자식이 있으면 연결합니다.', active: action == '삽입' ? value : successorValue, path: List.unmodifiable(path)));
  return StructureOperation(true, steps);
}
