import 'dart:async';
import 'package:flutter/material.dart';
import '../models/data_structure_practice.dart';
import '../services/stack_practice_engine.dart';
import '../services/queue_practice_engine.dart';
import '../services/linked_list_practice_engine.dart';
import '../services/bst_practice_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/data_structure_visuals.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

enum StructureKind { stack, queue, linkedList, bst }
class DataStructureScreen extends StatefulWidget {
  const DataStructureScreen({super.key, required this.kind});
  final StructureKind kind;
  @override
  State<DataStructureScreen> createState() => _DataStructureScreenState();
}
class _DataStructureScreenState extends State<DataStructureScreen> {
  int capacity = 5;
  QueueMode queueMode = QueueMode.linear;
  String get title => switch(widget.kind) { StructureKind.stack => '스택', StructureKind.queue => '큐', StructureKind.linkedList => '연결 리스트', StructureKind.bst => '이진 탐색 트리' };
  String get english => switch(widget.kind) { StructureKind.stack => 'Stack', StructureKind.queue => 'Queue', StructureKind.linkedList => 'Singly Linked List', StructureKind.bst => 'Binary Search Tree' };
  Object initial(bool example) {
    switch(widget.kind) {
      case StructureKind.stack:
        var s = createStack(example ? 3 : capacity);
        if (example) { for (final v in [10,20,30]) { s = stackOperation(s, 'Push', value: v).steps.last.state; } }
        return s;
      case StructureKind.queue:
        var q = createQueue(example ? 3 : capacity, queueMode);
        if (example) { for (final v in [10,20,30]) { q = queueOperation(q, 'Enqueue', value: v).steps.last.state; } }
        return q;
      case StructureKind.linkedList:
        var s = LinkedState([], 0);
        if (example) { for (final v in [10,20,30]) { s = linkedOperation(s, '뒤 삽입', value: v).steps.last.state; } }
        return s;
      case StructureKind.bst:
        var s = const TreeState(null, 0);
        if (example) { for (final v in [50,30,70,20,40,60,80]) { s = treeOperation(s, '삽입', value: v).steps.last.state; } }
        return s;
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar(title), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    AlgorithmOverviewCard(name: title, fullName: english, koreanName: title, category: widget.kind == StructureKind.bst ? '비선형 자료구조' : '선형 자료구조',
      definition: switch(widget.kind) { StructureKind.stack => '후입선출 LIFO 구조입니다. Push, Pop, Peek를 제공합니다.', StructureKind.queue => '선입선출 FIFO 구조입니다. Enqueue, Dequeue, Peek를 제공합니다.', StructureKind.linkedList => 'Node가 Next로 다음 노드를 가리키며 Head에서 순차 접근합니다.', StructureKind.bst => '왼쪽은 작은 값, 오른쪽은 큰 값을 갖는 이진 탐색 트리입니다.' },
      principle: switch(widget.kind) { StructureKind.stack => 'Push는 최상단 삽입, Pop은 제거, Peek는 조회입니다.', StructureKind.queue => 'Front는 다음 삭제 위치, Rear는 다음 삽입 위치입니다.', StructureKind.linkedList => '배열과 달리 노드 간 연결을 따라 접근하며 마지막은 NULL입니다.', StructureKind.bst => 'Root에서 비교해 자식을 선택하고 전위·중위·후위로 순회합니다.' },
      advantage: switch(widget.kind) { StructureKind.stack => '함수 호출과 실행 취소에 활용됩니다.', StructureKind.queue => '도착 순서대로 처리합니다.', StructureKind.linkedList => '위치를 찾은 후 연결을 바꾸어 삽입·삭제합니다.', StructureKind.bst => '트리 높이에 따라 빠른 탐색이 가능합니다.' },
      limitation: switch(widget.kind) { StructureKind.stack => '가득 차면 Overflow, 비면 Underflow입니다.', StructureKind.queue => '선형 큐는 삭제한 앞 공간을 재사용하지 않지만 원형 큐는 재사용합니다.', StructureKind.linkedList => '위치 탐색은 O(n), 연결 변경은 O(1)입니다.', StructureKind.bst => '삽입·탐색·삭제 O(h), 순회 O(n). 균형은 O(log n), 편향은 O(n)이며 자동 균형 조정은 없습니다.' }),
    const SizedBox(height: 16), archCard([const Text('실습 설정', style: archTitle), const SizedBox(height: 12),
      if (widget.kind == StructureKind.stack || widget.kind == StructureKind.queue)
        DropdownButtonFormField<int>(initialValue: capacity, decoration: archInput('용량'), items: [for (var i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i'))], onChanged: (v) { if (v != null) setState(() => capacity = v); }),
      if (widget.kind == StructureKind.queue) ...[const SizedBox(height: 12), DropdownButtonFormField<QueueMode>(initialValue: queueMode, decoration: archInput('큐 종류'), items: const [DropdownMenuItem(value: QueueMode.linear, child: Text('선형 큐')), DropdownMenuItem(value: QueueMode.circular, child: Text('원형 큐'))], onChanged: (v) { if (v != null) setState(() => queueMode = v); })],
      if (widget.kind == StructureKind.linkedList || widget.kind == StructureKind.bst) const Text('예제는 실습 시작 시 초기 상태로 불러옵니다.'),
      const SizedBox(height: 12), OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(48,48)), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _StructureSession(kind: widget.kind, title: title, initial: initial(true)))), child: const Text('기본 예제 불러오기')),
      const SizedBox(height: 12), FilledButton(style: archButton, onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _StructureSession(kind: widget.kind, title: title, initial: initial(false)))), child: const Text('실습 시작')),
    ])
  ])));
}
class _StructureSession extends StatefulWidget {
  const _StructureSession({required this.kind, required this.title, required this.initial});
  final StructureKind kind;
  final String title;
  final Object initial;
  @override
  State<_StructureSession> createState() => _StructureSessionState();
}
class _StructureSessionState extends State<_StructureSession> {
  final explanationStore = PracticeExplanationStore();
  late Object actual;
  final value = TextEditingController(), indexInput = TextEditingController();
  final history = <String>[];
  int successes = 0, failures = 0, index = 0;
  bool lastSuccess = true;
  List<StructureStep<dynamic>> steps = [];
  Timer? timer;
  String? error;
  Map<String, Object?>? explanationRequest;
  String selectedTreeAction = '삽입';
  bool get ready => steps.isEmpty || index == steps.length - 1;
  void clearExplanation() { explanationStore.clear(); setState(() => explanationRequest = null); }
  @override
  void initState() { super.initState(); actual = widget.initial; }
  void stop() { timer?.cancel(); timer = null; }
  @override
  void dispose() { stop(); value.dispose(); indexInput.dispose(); super.dispose(); }
  void run(String action) {
    if (!ready) return;
    try {
      int? number, position;
      final needsValue = switch(widget.kind) {
        StructureKind.stack => action == 'Push', StructureKind.queue => action == 'Enqueue',
        StructureKind.linkedList => ['앞 삽입','뒤 삽입','인덱스 삽입','값 탐색'].contains(action),
        StructureKind.bst => ['삽입','탐색','삭제'].contains(action),
      };
      if (needsValue) { number = int.tryParse(value.text); if (number == null || !RegExp(r'^-?\d+$').hasMatch(value.text)) throw const FormatException('데이터는 -999~999 정수입니다.'); }
      if (['인덱스 삽입','인덱스 삭제'].contains(action)) { position = int.tryParse(indexInput.text); if (position == null || !RegExp(r'^\d+$').hasMatch(indexInput.text)) throw const FormatException('0 이상의 인덱스를 입력하세요.'); }
      final StructureOperation<dynamic> operation = switch(widget.kind) {
        StructureKind.stack => stackOperation(actual as StackState, action, value: number),
        StructureKind.queue => queueOperation(actual as QueueState, action, value: number),
        StructureKind.linkedList => linkedOperation(actual as LinkedState, action, value: number, index: position),
        StructureKind.bst => treeOperation(actual as TreeState, action, value: number),
      };
      explanationStore.clear();
      final request = structureExplanationRequest(switch (widget.kind) {
        StructureKind.stack => 'stack', StructureKind.queue => 'queue',
        StructureKind.linkedList => 'linked_list', StructureKind.bst => 'bst',
      }, action, actual, operation, number, position);
      stop(); setState(() { actual = operation.steps.last.state; steps = operation.steps; index = 0; error = null; lastSuccess = operation.success;
        explanationRequest = request;
        if (operation.success) { successes++; } else { failures++; }
        history.add('${operation.steps.last.operation}: ${operation.steps.last.reason}'); });
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  void play() {
    if (timer != null) { setState(stop); return; }
    if (ready) return;
    setState(() { timer = Timer.periodic(const Duration(milliseconds: 800), (_) { if (!mounted) { stop(); return; } setState(() { index++; if (ready) stop(); }); }); });
  }
  void reset() { stop(); setState(() { actual = widget.initial is StackState ? createStack((widget.initial as StackState).capacity) : widget.initial is QueueState ? createQueue((widget.initial as QueueState).capacity, (widget.initial as QueueState).mode) : widget.initial is LinkedState ? LinkedState([], 0) : const TreeState(null,0); steps = []; history.clear(); successes = 0; failures = 0; index = 0; explanationRequest = null; }); }
  @override
  Widget build(BuildContext context) {
    final snapshot = steps.isEmpty ? actual : steps[index].state as Object;
    final actions = switch(widget.kind) {
      StructureKind.stack => ['Push','Pop','Peek'], StructureKind.queue => ['Enqueue','Dequeue','Peek'],
      StructureKind.linkedList => ['앞 삽입','뒤 삽입','인덱스 삽입','인덱스 삭제','값 탐색','초기화'],
      StructureKind.bst => ['삽입','탐색','삭제','전위 순회','중위 순회','후위 순회'],
    };
    return Scaffold(backgroundColor: archBg, appBar: archAppBar('${widget.title} 실습'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      if (widget.kind == StructureKind.bst) ...[
        archCard([
          const Text('연산 선택', style: archTitle),
          const SizedBox(height: 12),
          const Text('기본 연산'),
          Wrap(spacing: 8, children: [for (final action in ['삽입', '삭제', '탐색'])
            ChoiceChip(label: Text(action), selected: selectedTreeAction == action,
              onSelected: ready ? (_) { clearExplanation(); setState(() { selectedTreeAction = action; error = null; }); } : null)]),
          const SizedBox(height: 8),
          const Text('트리 순회'),
          Wrap(spacing: 8, children: [for (final action in ['전위 순회', '중위 순회', '후위 순회'])
            ChoiceChip(label: Text(action), selected: selectedTreeAction == action,
              onSelected: ready ? (_) { clearExplanation(); setState(() { selectedTreeAction = action; error = null; }); } : null)]),
          if (!selectedTreeAction.endsWith('순회'))
            TextField(controller: value, onChanged: (_) => clearExplanation(), decoration: archInput('데이터 (-999~999)'), keyboardType: const TextInputType.numberWithOptions(signed: true)),
          if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
          FilledButton(style: archButton, onPressed: ready ? () { FocusScope.of(context).unfocus(); run(selectedTreeAction); } : null, child: const Text('연산 실행')),
        ]),
        const SizedBox(height: 16),
      ],
      archCard([const Text('현재 자료구조', style: archTitle), const SizedBox(height: 12), StructureVisual(state: snapshot, active: steps.isEmpty ? null : steps[index].active,
        operation: steps.isEmpty ? null : steps[index].operation,
        reason: steps.isEmpty ? null : steps[index].reason,
        visited: steps.isEmpty ? const [] : steps[index].traversal,
        path: steps.isEmpty ? const [] : steps[index].path),
        if (steps.isNotEmpty && steps[index].path.isNotEmpty)
          Text('이동 경로: ${steps[index].path.join(' → ')}'),
        if (steps.isNotEmpty && steps[index].operation.endsWith('순회')) ...[
          const Text('방문 순서'),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (final item in steps[index].traversal)
              Container(margin: const EdgeInsets.only(right: 6), padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(8)),
                child: Text('$item')),
          ])),
        ],
        if (steps.isNotEmpty) Container(width: double.infinity, padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: !lastSuccess && ready ? const Color(0xFFFEE2E2) : const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(8)),
          child: Text('단계 ${index+1} / ${steps.length} · ${steps[index].operation}\n${steps[index].reason}',
            style: TextStyle(color: !lastSuccess && ready ? const Color(0xFFB91C1C) : archNavy))),
        if (!ready) const Text('재생을 완료한 후 다음 연산을 실행할 수 있습니다.', style: TextStyle(color: Color(0xFFC2410C))),
      ]), const SizedBox(height: 16),
      if (widget.kind != StructureKind.bst) ...[archCard([const Text('연산', style: archTitle),
        TextField(controller: value, onChanged: (_) => clearExplanation(), decoration: archInput('데이터 (-999~999)'), keyboardType: const TextInputType.numberWithOptions(signed: true)),
        if (widget.kind == StructureKind.linkedList) TextField(controller: indexInput, onChanged: (_) => clearExplanation(), decoration: archInput('인덱스 (0부터)'), keyboardType: TextInputType.number),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
        Wrap(spacing: 8, children: [for (final action in actions) OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(48,48)), onPressed: ready ? () => run(action) : null, child: Text(action))]),
      ]), const SizedBox(height: 16)], archCard([const Text('연산 기록', style: archTitle), for (final item in history) Text(item)]),
      if (ready && explanationRequest != null) ...[const SizedBox(height: 16), PracticeExplanationScope(store: explanationStore, child: PracticeExplanationCard(request: explanationRequest!))],
    ])), bottomNavigationBar: SafeArea(top: false, child: Container(color: Colors.white, padding: const EdgeInsets.all(8), child: Wrap(alignment: WrapAlignment.center, children: [
      IconButton(tooltip: '이전 단계', onPressed: index > 0 ? () { stop(); setState(() => index--); } : null, icon: const Icon(Icons.chevron_left)),
      SizedBox(width: 52, height: 52, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: archNavy, shape: const CircleBorder(), padding: EdgeInsets.zero), onPressed: play, child: Icon(timer == null ? Icons.play_arrow : Icons.pause, semanticLabel: timer == null ? '재생' : '일시정지'))),
      IconButton(tooltip: '다음 단계', onPressed: !ready ? () { stop(); setState(() => index++); } : null, icon: const Icon(Icons.chevron_right)),
      TextButton(style: TextButton.styleFrom(minimumSize: const Size(48,48)), onPressed: ready ? () { stop(); Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('실습 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        archCard([const Text('최종 상태', style: archTitle), StructureVisual(state: actual), Text('전체 ${history.length} · 성공 $successes · 실패 $failures'),
          for (final item in history) Text(item), const SizedBox(height: 12),
          Text(widget.kind == StructureKind.bst ? '삽입·탐색·삭제 O(h), 순회 O(n). 균형 O(log n), 편향 O(n).' : widget.kind == StructureKind.linkedList ? '위치 탐색 O(n), 연결 변경 O(1).' : '삽입·삭제·조회 O(1).'),
          FilledButton(style: archButton, onPressed: () { Navigator.pop(context); reset(); }, child: const Text('다시 실습하기'))]),
      ]))))); } : null, child: const Text('결과 확인')),
    ]))));
  }
}
