import '../models/data_structure_practice.dart';
StructureOperation<LinkedState> linkedOperation(LinkedState state, String action, {int? value, int? index}) {
  if (!['앞 삽입','뒤 삽입','인덱스 삽입','인덱스 삭제','값 탐색','초기화'].contains(action)) throw const FormatException('지원하지 않는 연산입니다.');
  if (['앞 삽입','뒤 삽입','인덱스 삽입','값 탐색'].contains(action)) { if (value == null) throw const FormatException('데이터를 입력하세요.'); validateStructureValue(value); }
  final nodes = [...state.nodes];
  final steps = <StructureStep<LinkedState>>[StructureStep(state, action, '연산 전 연결 상태입니다.')];
  void trace(int i) => steps.add(StructureStep(state, action, '인덱스 $i 노드를 확인합니다.', active: i));
  if (action == '초기화') {
    final next = LinkedState([], state.nextId); steps.add(StructureStep(next, action, 'Head를 NULL로 변경합니다.'));
    return StructureOperation(true, steps);
  }
  if (action == '값 탐색') {
    for (var i = 0; i < nodes.length; i++) {
      trace(i);
      if (nodes[i].value == value) { steps.add(StructureStep(state, action, '$value 발견: 인덱스 $i, 비교 ${i+1}회.', active: i, value: i)); return StructureOperation(true, steps, result: i); }
    }
    steps.add(StructureStep(state, action, '$value 없음: 비교 ${nodes.length}회.'));
    return StructureOperation(false, steps, result: -1);
  }
  final insertion = action != '인덱스 삭제';
  final at = action == '앞 삽입' ? 0 : action == '뒤 삽입' ? nodes.length : index;
  if (at == null || at < 0 || at > nodes.length || (!insertion && at == nodes.length) || (insertion && nodes.length == 12)) {
    steps.add(StructureStep(state, action, '범위 또는 최대 노드 수를 초과하여 상태를 유지합니다.'));
    return StructureOperation(false, steps);
  }
  for (var i = 0; i < at; i++) { trace(i); }
  if (!insertion) { trace(at); }
  int? result;
  var nextId = state.nextId;
  if (insertion) { nodes.insert(at, ListNode(nextId++, value!)); } else { result = nodes.removeAt(at).value; }
  final next = LinkedState(nodes, nextId);
  steps.add(StructureStep(next, action, insertion ? '인덱스 $at에 노드를 삽입하고 연결을 변경합니다.' : '인덱스 $at 노드를 제거하고 다음 노드를 연결합니다.', active: insertion ? at : null, value: result));
  return StructureOperation(true, steps, result: result);
}
