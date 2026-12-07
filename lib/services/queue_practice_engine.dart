import '../models/data_structure_practice.dart';
QueueState createQueue(int capacity, QueueMode mode) {
  if (capacity < 1 || capacity > 10) throw const FormatException('용량은 1~10입니다.');
  return QueueState(capacity, mode, List.filled(capacity, null), 0, 0, 0);
}
StructureOperation<QueueState> queueOperation(QueueState state, String action, {int? value}) {
  if (!['Enqueue','Dequeue','Peek'].contains(action)) throw const FormatException('지원하지 않는 연산입니다.');
  if (action == 'Enqueue') { if (value == null) throw const FormatException('정수를 입력하세요.'); validateStructureValue(value); }
  final label = action == 'Enqueue' ? 'Enqueue($value)' : action;
  final steps = <StructureStep<QueueState>>[StructureStep(state, label, '연산 전 상태입니다.', active: action == 'Enqueue' ? state.rear : state.front)];
  if (action == 'Enqueue' && (state.count == state.capacity || (state.mode == QueueMode.linear && state.rear == state.capacity))) {
    steps.add(StructureStep(state, label, '삽입 실패: ${state.mode == QueueMode.linear && state.count < state.capacity ? '선형 큐는 앞의 빈 공간을 재사용하지 않습니다.' : '큐가 가득 찼습니다.'}'));
    return StructureOperation(false, steps);
  }
  if (action != 'Enqueue' && state.count == 0) {
    steps.add(StructureStep(state, label, '삭제 또는 조회 실패: 큐가 비었습니다.'));
    return StructureOperation(false, steps);
  }
  final slots = [...state.slots]; var front = state.front, rear = state.rear, count = state.count;
  int? result;
  if (action == 'Enqueue') { slots[rear] = value; rear = state.mode == QueueMode.circular ? (rear + 1) % state.capacity : rear + 1; count++; }
  else { result = slots[front]; if (action == 'Dequeue') { slots[front] = null; front = state.mode == QueueMode.circular ? (front + 1) % state.capacity : front + 1; count--; } }
  final next = QueueState(state.capacity, state.mode, slots, front, rear, count);
  steps.add(StructureStep(next, label, 'FIFO 순서로 처리합니다. Front ${state.front} → $front, Rear ${state.rear} → $rear.${result == null ? '' : ' 반환값 $result.'}', value: result));
  return StructureOperation(true, steps, result: result);
}
