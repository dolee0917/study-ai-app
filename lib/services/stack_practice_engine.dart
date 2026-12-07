import '../models/data_structure_practice.dart';
StackState createStack(int capacity) {
  if (capacity < 1 || capacity > 10) throw const FormatException('용량은 1~10입니다.');
  return StackState(capacity, []);
}
StructureOperation<StackState> stackOperation(StackState state, String action, {int? value}) {
  if (!['Push','Pop','Peek'].contains(action)) throw const FormatException('지원하지 않는 연산입니다.');
  if (action == 'Push') { if (value == null) throw const FormatException('정수를 입력하세요.'); validateStructureValue(value); }
  final label = action == 'Push' ? 'Push($value)' : action;
  final steps = <StructureStep<StackState>>[StructureStep(state, label, '연산 전 상태입니다.', active: action == 'Push' ? state.top + 1 : state.top)];
  if (action == 'Push' && state.values.length == state.capacity) {
    steps.add(StructureStep(state, label, 'Overflow: 스택이 가득 차 상태를 유지합니다.'));
    return StructureOperation(false, steps);
  }
  if (action != 'Push' && state.values.isEmpty) {
    steps.add(StructureStep(state, label, 'Underflow: 스택이 비어 상태를 유지합니다.'));
    return StructureOperation(false, steps);
  }
  final values = [...state.values];
  final int? result = action == 'Push' ? null : values.last;
  if (action == 'Push') { values.add(value!); } else if (action == 'Pop') { values.removeLast(); }
  final next = StackState(state.capacity, values);
  steps.add(StructureStep(next, label, 'TOP ${state.top} → ${next.top}. ${result == null ? '' : '반환값 $result. '}${action == 'Peek' ? '최상단을 조회하고 상태를 유지합니다.' : 'LIFO에 따라 최상단을 처리합니다.'}', active: next.top, value: result));
  return StructureOperation(true, steps, result: result);
}
