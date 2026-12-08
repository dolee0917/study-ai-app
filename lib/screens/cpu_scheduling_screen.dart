import 'dart:async';
import 'package:flutter/material.dart';
import '../models/cpu_scheduling.dart';
import '../models/algorithm_overview.dart';
import '../services/cpu_scheduling_engine.dart';
import '../widgets/process_timeline.dart';
import '../widgets/rr_quantum_comparison.dart';
import '../widgets/algorithm_illustration.dart';
import '../widgets/practice_controls.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class CpuSchedulingScreen extends StatefulWidget {
  const CpuSchedulingScreen({super.key});
  @override
  State<CpuSchedulingScreen> createState() => _CpuSchedulingScreenState();
}

class _RowInput {
  _RowInput(String id, String arrival, String burst)
      : id = TextEditingController(text: id), arrival = TextEditingController(text: arrival), burst = TextEditingController(text: burst);
  final TextEditingController id, arrival, burst;
  void dispose() { id.dispose(); arrival.dispose(); burst.dispose(); }
}

class _CpuSchedulingScreenState extends State<CpuSchedulingScreen> {
  final _rows = <_RowInput>[_RowInput('P1', '0', '5')];
  final _quantum = TextEditingController(text: '2');
  CpuAlgorithm _algorithm = CpuAlgorithm.fcfs;
  Map<CpuAlgorithm, CpuResult>? _results;
  String? _error;
  Timer? _timer;
  final _changes = ValueNotifier<int>(0);
  final _ganttScroll = ScrollController();
  final _explanationStore = PracticeExplanationStore();
  int _index = 0, _speed = 800, _runQuantum = 2;
  int _comparisonMetric = 0;
  CpuResult get _result => _results![_algorithm]!;
  void _stop() { _timer?.cancel(); _timer = null; }
  void _invalidate() { _stop(); _explanationStore.clear(); setState(() { _results = null; _index = 0; _error = null; }); }
  @override
  void dispose() { _stop(); _changes.dispose(); _ganttScroll.dispose(); for (final row in _rows) { row.dispose(); } _quantum.dispose(); super.dispose(); }
  void _change(VoidCallback action) {
    setState(action); _changes.value++;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_ganttScroll.hasClients) return;
      final position = _ganttScroll.position;
      _ganttScroll.jumpTo((_index * 32.0 - position.viewportDimension / 2).clamp(position.minScrollExtent, position.maxScrollExtent));
    });
  }
  Future<void> _openSimulation() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ListenableBuilder(
      listenable: _changes, builder: (context, _) => PopScope(
        onPopInvokedWithResult: (didPop, _) { if (didPop) _stop(); }, child: Scaffold(
        appBar: AppBar(title: const Text('CPU 스케줄링 시뮬레이션')),
        body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [_visualization()])),
        bottomNavigationBar: PracticePlaybackControls(index: _index, length: _result.steps.length,
          playing: _timer != null, speed: _speed, onPlay: _play,
          onMove: (index) { _stop(); _change(() => _index = index); },
          onSpeed: (speed) { _stop(); _change(() => _speed = speed); },
          onResults: () => _openResults(context)),
      )),
    )));
    _stop();
  }
  Future<void> _openResults(BuildContext routeContext) async {
    _stop(); _change(() {});
    int? firstQuantum = 1, secondQuantum = 4;
    final processes = _result.metrics.map((m) => m.process).toList();
    await Navigator.of(routeContext).push(MaterialPageRoute<void>(builder: (context) => PracticeExplanationScope(store: _explanationStore, child: StatefulBuilder(builder: (context, update) => Scaffold(
      appBar: AppBar(title: const Text('CPU 스케줄링 결과')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('전체 시뮬레이션 결과입니다.'), const SizedBox(height: 12),
        PracticeResultMetrics(items: [
          (label: '평균 대기 시간', value: _result.averageWaiting.toStringAsFixed(2), color: const Color(0xFF2563EB)),
          (label: '평균 반환 시간', value: _result.averageTurnaround.toStringAsFixed(2), color: const Color(0xFF2563EB)),
          (label: '평균 응답 시간', value: _result.averageResponse.toStringAsFixed(2), color: const Color(0xFF2563EB)),
          (label: 'CPU 이용률', value: '${(_result.utilization * 100).toStringAsFixed(1)}%', color: const Color(0xFF15803D)),
          (label: '전체 실행 시간', value: '${_result.finish}', color: const Color(0xFF2563EB)),
        ]),
        const SizedBox(height: 12), _metrics(), _fullGantt(), const Text('전체 프로세스별 실행 타임라인'), ProcessTimeline(result: _result, currentTime: _result.finish),
        if (_algorithm == CpuAlgorithm.rr) RrQuantumComparison(processes: processes, onQuantumsChanged: (first, second) {
          update(() { firstQuantum = first; secondQuantum = second; });
        }),
        _comparison(),
        PracticeExplanationCard(request: cpuExplanationRequest(_result, _runQuantum, _results!.values,
          quantumComparison: _algorithm == CpuAlgorithm.rr ? [
            for (final q in [firstQuantum, secondQuantum]) if (q != null)
              (quantum: q, result: simulateCpu(CpuAlgorithm.rr, processes, quantum: q)),
          ] : [])),
        FilledButton(onPressed: () { final navigator = Navigator.of(context); navigator.pop(); navigator.pop(); },
          child: const Text('다시 실습하기')),
      ])),
    )))));
  }
  void _replaceRows(List<_RowInput> rows) {
    for (final row in _rows) { row.dispose(); }
    _rows..clear()..addAll(rows);
    _invalidate();
  }
  void _run() {
    _stop();
    if (_results != null) { setState(() => _index = 0); _openSimulation(); return; }
    try {
      final ids = <String>{};
      final processes = <CpuProcess>[];
      for (final row in _rows) {
        final id = row.id.text.trim();
        final arrival = int.tryParse(row.arrival.text);
        final burst = int.tryParse(row.burst.text);
        if (id.isEmpty || !ids.add(id) || arrival == null || burst == null ||
            !RegExp(r'^\d+$').hasMatch(row.arrival.text) || !RegExp(r'^\d+$').hasMatch(row.burst.text)) {
          throw const FormatException('고유한 ID와 정수 도착·실행 시간을 입력하세요.');
        }
        processes.add(CpuProcess(id, arrival, burst));
      }
      final q = int.tryParse(_quantum.text);
      if (q == null || !RegExp(r'^\d+$').hasMatch(_quantum.text) || q < 1 || q > 100) {
        throw const FormatException('비교에 사용할 타임 퀀텀은 1~100이어야 합니다.');
      }
      final results = {for (final a in CpuAlgorithm.values) a: simulateCpu(a, processes, quantum: q)};
      setState(() { _results = results; _runQuantum = q; _index = 0; _error = null; });
      _openSimulation();
    } on FormatException catch (e) { setState(() { _results = null; _error = e.message; }); }
  }
  void _play() {
    if (_timer != null) { _change(_stop); return; }
    if (_index >= _result.steps.length - 1) return;
    _change(() { _timer = Timer.periodic(Duration(milliseconds: _speed), (_) {
      if (!mounted || _results == null) { _stop(); return; }
      _change(() { _index++; if (_index >= _result.steps.length - 1) _stop(); });
    }); });
  }
  Widget _card(Widget child) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(16), child: child));
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    appBar: AppBar(title: const Text('CPU 스케줄링'), backgroundColor: const Color(0xFF0B1F3B), foregroundColor: Colors.white),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Column(children: [PracticeAlgorithmOptions<CpuAlgorithm>(values: CpuAlgorithm.values, selected: _algorithm,
        label: (value) => value.name.toUpperCase(), onSelected: (value) { _algorithm = value; _invalidate(); }),
      const SizedBox(height: 12), AlgorithmOverviewSection(overview: cpuAlgorithmOverviews[_algorithm]!),
      const SizedBox(height: 12),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('시뮬레이션 설정', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (MediaQuery.sizeOf(context).width >= 360 && MediaQuery.textScalerOf(context).scale(1) <= 1.3)
          const Padding(padding: EdgeInsets.only(top: 12), child: Row(children: [
            Expanded(flex: 3, child: Text('프로세스 ID')), SizedBox(width: 8),
            Expanded(flex: 2, child: Text('도착 시간')), SizedBox(width: 8),
            Expanded(flex: 2, child: Text('실행 시간')), SizedBox(width: 48),
          ])),
        for (var i = 0; i < _rows.length; i++) Padding(padding: const EdgeInsets.only(top: 12), child:
          MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? _compactProcess(i) : Row(children: [
          Expanded(flex: 3, child: TextField(controller: _rows[i].id, onChanged: (_) => _invalidate(), decoration: const InputDecoration(hintText: 'ID'))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: TextField(controller: _rows[i].arrival, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: '도착'))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: TextField(controller: _rows[i].burst, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: '실행'))),
          IconButton(tooltip: '프로세스 삭제', onPressed: _rows.length == 1 ? null : () { final removed = _rows.removeAt(i); _invalidate(); WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose()); }, icon: const Icon(Icons.delete_outline)),
        ])),
        TextButton.icon(onPressed: _rows.length == 10 ? null : () { _rows.add(_RowInput('P${_rows.length + 1}', '0', '1')); _invalidate(); }, icon: const Icon(Icons.add), label: const Text('프로세스 추가')),
        if (_algorithm == CpuAlgorithm.rr) TextField(controller: _quantum, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '타임 퀀텀 (1~100)')),
        if (_algorithm != CpuAlgorithm.rr) Text('RR 비교 타임 퀀텀: ${_quantum.text} (RR 선택 시 변경)', style: const TextStyle(fontSize: 13)),
        if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
        Wrap(spacing: 8, children: [
          OutlinedButton(onPressed: () { _quantum.text = '2'; _replaceRows([_RowInput('P1','0','5'), _RowInput('P2','1','3'), _RowInput('P3','2','1'), _RowInput('P4','3','2')]); }, child: const Text('예제 입력')),
          OutlinedButton(onPressed: () { _algorithm = CpuAlgorithm.fcfs; _quantum.text = '2'; _replaceRows([_RowInput('', '', '')]); }, child: const Text('초기화')),
          FilledButton(onPressed: _run, child: const Text('시뮬레이션 실행')),
        ]),
      ]))]),
    ])));

  Widget _compactProcess(int i) => _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [Expanded(child: Text('프로세스 ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w600))),
      IconButton(tooltip: '프로세스 삭제', onPressed: _rows.length == 1 ? null : () {
        final removed = _rows.removeAt(i); _invalidate(); WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
      }, icon: const Icon(Icons.delete_outline))]),
    TextField(controller: _rows[i].id, onChanged: (_) => _invalidate(), decoration: const InputDecoration(labelText: '프로세스 ID')),
    const SizedBox(height: 8),
    TextField(controller: _rows[i].arrival, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '도착 시간')),
    const SizedBox(height: 8),
    TextField(controller: _rows[i].burst, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '실행 시간')),
  ]));

  Widget _visualization() {
    final result = _result;
    final step = result.steps[_index];
    final ids = result.metrics.map((m) => m.process.id).toList();
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('현재 시간: ${step.end} · 단계 ${_index + 1}/${result.steps.length}'),
      const SizedBox(height: 8), LinearProgressIndicator(value: (_index + 1) / result.steps.length),
      const SizedBox(height: 12),
      Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(
        color: step.running == null ? const Color(0xFFF1F5F9) : const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('현재 실행 프로세스'),
          Text(step.running ?? 'Idle', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
          Text('실행 구간 ${step.start}–${step.end}'),
          if (step.running != null) Text('단계 종료 후 남은 시간: ${step.remaining[step.running] ?? 0}'),
        ])),
      const SizedBox(height: 12),
      const Text('준비 큐 (단계 시작)'),
      if (step.ready.isEmpty) const Text('없음') else
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final id in step.ready) Padding(padding: const EdgeInsets.only(right: 8), child: Chip(
            label: Text('$id · 남은 시간 ${step.remaining[id]}'), backgroundColor: const Color(0xFFEAF2FF))),
        ])),
      Text(step.reason),
      const SizedBox(height: 12),
      const Text('간트 차트', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SingleChildScrollView(controller: _ganttScroll, scrollDirection: Axis.horizontal, child: Row(children: [
        for (var i = 0; i < result.steps.length; i++) Column(children: [
          Container(key: ValueKey('cpu-gantt-$i'), width: 32, height: 48, alignment: Alignment.center,
            decoration: BoxDecoration(color: i > _index ? const Color(0xFFF1F5F9) : result.steps[i].running == null ? Colors.grey : processColor(ids, result.steps[i].running!),
              border: Border.all(color: i == _index ? Colors.black : Colors.white, width: i == _index ? 3 : 1)),
            child: Text(i > _index ? '–' : result.steps[i].running ?? 'Idle', overflow: TextOverflow.ellipsis, style: TextStyle(color: i > _index ? Colors.grey : Colors.white))),
          Text('${result.steps[i].start}–${result.steps[i].end}', style: const TextStyle(fontSize: 11)),
        ]),
      ])),
      const SizedBox(height: 8),
      const Text('프로세스별 실행 타임라인', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ProcessTimeline(result: result, currentTime: step.end),
      const SizedBox(height: 8),
      Text.rich(TextSpan(children: [const TextSpan(text: '남은 실행 시간 (단계 종료): '),
        for (final entry in step.remaining.entries) TextSpan(text: '${entry.key}: ${entry.value}  ',
          style: TextStyle(color: processColor(ids, entry.key), fontWeight: FontWeight.w600))])),
      Text.rich(TextSpan(children: [const TextSpan(text: '완료: '),
        if (step.completed.isEmpty) const TextSpan(text: '없음') else for (final id in step.completed)
          TextSpan(text: '$id  ', style: TextStyle(color: processColor(ids, id), fontWeight: FontWeight.w600))])),
      const SizedBox(height: 12),
      const Text('프로세스 상태 (단계 종료)', style: TextStyle(fontWeight: FontWeight.w600)),
      for (final metric in result.metrics) _processStatus(metric, step),
    ]));
  }
  Widget _processStatus(CpuMetrics metric, CpuStep step) {
    final id = metric.process.id;
    final complete = step.completed.contains(id);
    final notArrived = metric.process.arrival >= step.end;
    final running = !complete && !notArrived && step.running == id;
    final label = complete ? '완료' : notArrived ? '미도착' : running ? '실행 중 (이번 구간)' : '준비';
    final foreground = complete ? const Color(0xFF15803D) : notArrived ? const Color(0xFF64748B) : running ? const Color(0xFF2563EB) : const Color(0xFFC2410C);
    final background = complete ? const Color(0xFFDCFCE7) : notArrived ? const Color(0xFFF1F5F9) : running ? const Color(0xFFEAF2FF) : const Color(0xFFFFEDD5);
    return Padding(padding: const EdgeInsets.only(top: 6), child: Container(
      key: ValueKey('cpu-status-$id'), width: double.infinity, padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
      child: Text('$id · 남은 시간 ${step.remaining[id] ?? metric.process.burst} · $label', style: TextStyle(color: foreground)),
    ));
  }
  Widget _metrics() => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('전체 프로세스 결과', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    for (final m in _result.metrics) Text('${m.process.id} · 최초 ${m.firstStart} · 완료 ${m.completion} · 반환 ${m.turnaround} · 대기 ${m.waiting} · 응답 ${m.response}'),
    Text('평균 반환 ${_result.averageTurnaround.toStringAsFixed(2)} · 대기 ${_result.averageWaiting.toStringAsFixed(2)} · 응답 ${_result.averageResponse.toStringAsFixed(2)}'),
    Text('CPU 이용률 ${(_result.utilization * 100).toStringAsFixed(1)}% · 전체 완료 ${_result.finish}'),
  ]));
  Widget _fullGantt() {
    final ids = _result.metrics.map((m) => m.process.id).toList();
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('전체 간트 차트', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (final step in _result.steps) Column(children: [
          Container(width: 32, height: 48, alignment: Alignment.center,
            color: step.running == null ? Colors.grey : processColor(ids, step.running!),
            child: Text(step.running ?? 'Idle', overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white))),
          Text('${step.start}–${step.end}', style: const TextStyle(fontSize: 11)),
        ]),
      ])),
    ]));
  }
  Widget _comparison() {
    Widget metric(String label, double Function(CpuResult) value) {
      final maximum = _results!.values.map(value).reduce((a, b) => a > b ? a : b);
      final minimum = _results!.values.map(value).reduce((a, b) => a < b ? a : b);
      final winners = _results!.values.where((r) => value(r) == minimum).map((r) => r.algorithm.name.toUpperCase()).join(', ');
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label · 최소: $winners'),
        for (final r in _results!.values) ...[
          Text('${r.algorithm.name.toUpperCase()}: ${value(r).toStringAsFixed(2)}${value(r) == minimum ? ' · 최소' : ''}'),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
            minHeight: 20, value: maximum == 0 ? 0 : value(r) / maximum,
            color: value(r) == minimum ? const Color(0xFF2563EB) : const Color(0xFF94A3B8), backgroundColor: const Color(0xFFE2E8F0)))],
        const SizedBox(height: 12),
      ]);
    }
    return _card(StatefulBuilder(builder: (context, update) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('알고리즘 비교', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      Text('동일 입력 · RR 타임 퀀텀: $_runQuantum'),
      DropdownButton<int>(value: _comparisonMetric, items: const [
        DropdownMenuItem(value: 0, child: Text('평균 대기 시간')),
        DropdownMenuItem(value: 1, child: Text('평균 반환 시간')),
        DropdownMenuItem(value: 2, child: Text('평균 응답 시간')),
      ], onChanged: (value) { if (value != null) update(() => _comparisonMetric = value); }),
      switch (_comparisonMetric) {
        1 => metric('평균 반환 시간', (r) => r.averageTurnaround),
        2 => metric('평균 응답 시간', (r) => r.averageResponse),
        _ => metric('평균 대기 시간', (r) => r.averageWaiting),
      },
    ])));
  }
}
