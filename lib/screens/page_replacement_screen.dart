import 'dart:async';
import 'package:flutter/material.dart';
import '../models/page_replacement.dart';
import '../models/algorithm_overview.dart';
import '../services/page_replacement_engine.dart';
import '../widgets/algorithm_illustration.dart';
import '../widgets/practice_controls.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class PageReplacementScreen extends StatefulWidget {
  const PageReplacementScreen({super.key});
  @override
  State<PageReplacementScreen> createState() => _PageReplacementScreenState();
}

class _PageReplacementScreenState extends State<PageReplacementScreen> {
  final _input = TextEditingController();
  PageAlgorithm _algorithm = PageAlgorithm.fifo;
  int _frameCount = 3, _index = 0, _speed = 800;
  Map<PageAlgorithm, PageResult>? _results;
  Timer? _timer;
  final _changes = ValueNotifier<int>(0);
  final _historyScroll = ScrollController();
  final _referenceScroll = ScrollController();
  final _explanationStore = PracticeExplanationStore();
  String? _error;
  PageResult get _result => _results![_algorithm]!;

  void _stop() { _timer?.cancel(); _timer = null; }
  void _invalidate() { _stop(); _explanationStore.clear(); setState(() { _results = null; _index = 0; _error = null; }); }
  @override
  void dispose() { _stop(); _changes.dispose(); _historyScroll.dispose(); _referenceScroll.dispose(); _input.dispose(); super.dispose(); }

  void _change(VoidCallback action) {
    setState(action); _changes.value++;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final controller in [_historyScroll, _referenceScroll]) {
        if (controller.hasClients) {
          controller.jumpTo((_index * 54.0 - controller.position.viewportDimension / 2)
              .clamp(controller.position.minScrollExtent, controller.position.maxScrollExtent));
        }
      }
    });
  }

  Future<void> _openSimulation() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ListenableBuilder(
      listenable: _changes, builder: (context, _) => PopScope(
        onPopInvokedWithResult: (didPop, _) { if (didPop) _stop(); }, child: Scaffold(
        appBar: AppBar(title: const Text('페이지 교체 시뮬레이션')),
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
    await Navigator.of(routeContext).push(MaterialPageRoute<void>(builder: (context) => PracticeExplanationScope(store: _explanationStore, child: Scaffold(
      appBar: AppBar(title: const Text('페이지 교체 결과')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('전체 시뮬레이션 결과입니다.'), const SizedBox(height: 12),
        PracticeResultMetrics(items: [
          (label: '전체 페이지 부재', value: '${_result.faults}회', color: const Color(0xFFB91C1C)),
          (label: '전체 페이지 적중', value: '${_result.hits}회', color: const Color(0xFF15803D)),
          (label: '페이지 부재율', value: '${(_result.faultRate * 100).toStringAsFixed(1)}%', color: const Color(0xFFB91C1C)),
          (label: '페이지 적중률', value: '${(_result.hitRate * 100).toStringAsFixed(1)}%', color: const Color(0xFF15803D)),
        ]),
        const SizedBox(height: 12),
        _completeHistory(), _comparison(),
        PracticeExplanationCard(request: pageExplanationRequest(_result, _frameCount, _results!.values)),
        FilledButton(onPressed: () { final navigator = Navigator.of(context); navigator.pop(); navigator.pop(); },
          child: const Text('다시 실습하기')),
      ])),
    ))));
  }

  Widget _completeHistory() => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('전체 단계 기록', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(key: const ValueKey('result-fixed-labels'), children: [
        _historyCell('참조'), for (var f = 0; f < _frameCount; f++) _historyCell('F${f + 1}'), _historyCell('결과'),
      ]),
      Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (final step in _result.steps) Column(children: [
          _historyCell('${step.page}'),
          for (var f = 0; f < _frameCount; f++) _historyCell(step.after[f]?.toString() ?? '–'),
          _historyCell(step.fault ? '부재' : '적중'),
        ]),
      ]))),
    ]),
  ]));

  Widget _historyCell(String value) => Container(width: 54, height: 40, alignment: Alignment.center,
    decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0))),
    child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis));

  void _run() {
    _stop();
    if (_results != null) { setState(() => _index = 0); _openSimulation(); return; }
    try {
      final refs = parsePageReferences(_input.text);
      final results = {for (final a in PageAlgorithm.values) a: simulatePages(a, refs, _frameCount)};
      setState(() { _results = results; _index = 0; _error = null; });
      _openSimulation();
    } on FormatException catch (e) {
      setState(() { _results = null; _error = e.message; });
    }
  }

  void _play() {
    if (_timer != null) { _change(_stop); return; }
    if (_index >= _result.steps.length - 1) return;
    _change(() {
      _timer = Timer.periodic(Duration(milliseconds: _speed), (_) {
        if (!mounted || _results == null) { _stop(); return; }
        _change(() {
          if (_index < _result.steps.length - 1) _index++;
          if (_index >= _result.steps.length - 1) _stop();
        });
      });
    });
  }

  Widget _card(Widget child) => Card(color: Colors.white, elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    margin: const EdgeInsets.only(bottom: 12), child: Padding(padding: const EdgeInsets.all(16), child: child));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    appBar: AppBar(title: const Text('페이지 교체 알고리즘'), backgroundColor: const Color(0xFF0B1F3B), foregroundColor: Colors.white),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Column(children: [
      PracticeAlgorithmOptions<PageAlgorithm>(values: PageAlgorithm.values, selected: _algorithm,
        label: (value) => value.name.toUpperCase(), onSelected: (value) { _algorithm = value; _invalidate(); }),
      const SizedBox(height: 12),
      AlgorithmOverviewSection(overview: pageAlgorithmOverviews[_algorithm]!),
      const SizedBox(height: 12),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('시뮬레이션 설정', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(controller: _input, onChanged: (_) => _invalidate(),
          decoration: InputDecoration(labelText: '페이지 참조열', hintText: '1, 2, 3, 1, 4, 2, 5',
            errorText: _error, border: const OutlineInputBorder())),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(key: ValueKey('frames-$_frameCount'), initialValue: _frameCount,
          decoration: const InputDecoration(labelText: '프레임 수', border: OutlineInputBorder()),
          items: [for (var i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i개'))],
          onChanged: (v) { if (v != null) { _frameCount = v; _invalidate(); } }),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(onPressed: () { _input.text = '1, 2, 3, 1, 4, 2, 5'; _frameCount = 3; _invalidate(); }, child: const Text('예제 입력')),
          OutlinedButton(onPressed: () { _input.clear(); _frameCount = 3; _algorithm = PageAlgorithm.fifo; _invalidate(); }, child: const Text('초기화')),
          FilledButton(onPressed: _run, child: const Text('시뮬레이션 실행')),
        ]),
      ]))]),
    ])),
  );

  Widget _visualization() {
    final result = _result;
    final step = result.steps[_index];
    Widget cell(String text, {Key? key, Color? color, Color? foreground, bool bold = false}) => Container(
      key: key,
      width: 54, height: 40, alignment: Alignment.center,
      decoration: BoxDecoration(color: color, border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Text(text, style: TextStyle(color: foreground, fontWeight: bold ? FontWeight.bold : FontWeight.normal)));
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('단계 ${_index + 1} / ${result.steps.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: (_index + 1) / result.steps.length),
      const SizedBox(height: 12),
      const Text('참조 문자열'),
      SingleChildScrollView(controller: _referenceScroll, scrollDirection: Axis.horizontal, child: Row(children: [
        for (var i = 0; i < result.steps.length; i++) Container(width: 48, height: 40, margin: const EdgeInsets.only(right: 6),
          alignment: Alignment.center, decoration: BoxDecoration(color: i < _index ? const Color(0xFFEAF2FF) : Colors.white,
            border: Border.all(color: i == _index ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0), width: i == _index ? 2 : 1),
            borderRadius: BorderRadius.circular(8)), child: Text('${result.steps[i].page}')),
      ])),
      const SizedBox(height: 12),
      Text('현재 참조 페이지: ${step.page}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (var f = 0; f < step.after.length; f++)
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(12), border: Border.all(color: step.changedFrame == f && step.fault ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0), width: step.changedFrame == f && step.fault ? 2 : 1)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [Text('프레임 ${f + 1}'), Text(step.after[f]?.toString() ?? '비어 있음',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))]))]),
      const SizedBox(height: 8),
      SizedBox(height: ((_frameCount + 2) * 40.0).clamp(0, 300), child: SingleChildScrollView(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(key: const ValueKey('page-fixed-labels'), children: [cell('참조'), for (var f = 0; f < _frameCount; f++) cell('F${f + 1}'), cell('결과')]),
          Expanded(child: SingleChildScrollView(controller: _historyScroll, scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < result.steps.length; i++)
            Column(children: [
              cell('${result.steps[i].page}', color: i == _index ? const Color(0xFFEAF2FF) : null, bold: i == _index),
              for (var f = 0; f < _frameCount; f++)
                cell(i > _index ? '–' : result.steps[i].after[f]?.toString() ?? '–', key: ValueKey('page-frame-$i-$f'),
                  color: i <= _index && result.steps[i].changedFrame == f ? const Color(0xFFEAF2FF) : null,
                  bold: i <= _index && result.steps[i].changedFrame == f),
              cell(i > _index ? '–' : result.steps[i].fault ? 'F' : 'H', key: ValueKey('page-result-$i'), foreground: result.steps[i].fault ? Colors.red.shade900 : Colors.green.shade900,
                color: i > _index ? null : result.steps[i].fault ? Colors.red.shade100 : Colors.green.shade100, bold: i <= _index),
            ]),
        ]))),
        ]))),
      const SizedBox(height: 8),
      Text(step.reason),
      Text('현재 단계 누적: 부재 ${step.faults}회 · 적중 ${step.hits}회'),
      if (_algorithm == PageAlgorithm.clock) ...[
        Text('참조 비트: ${step.bitsAfter.join(', ')} · 다음 포인터: 프레임 ${step.pointerAfter + 1}'),
        if (step.clockScan.isEmpty) const Text('탐색 없음') else
          for (final scan in step.clockScan)
            Text('프레임 ${scan.frame + 1}: ${scan.bitBefore} → ${scan.bitAfter}, ${scan.selected ? '적재' : '다음 프레임으로 이동'} (포인터 ${scan.nextPointer + 1})'),
      ],
    ]));
  }

  Widget _comparison() {
    final best = _results!.values.map((r) => r.faults).reduce((a, b) => a < b ? a : b);
    final winners = _results!.values.where((r) => r.faults == best).map((r) => r.algorithm.name.toUpperCase()).join(', ');
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('전체 결과 및 알고리즘 비교', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      Text('총 참조 ${_result.steps.length}회 · 최소 부재: $winners'),
      const SizedBox(height: 8),
      for (final result in _results!.values) ...[
        Text('${result.algorithm.name.toUpperCase()} · 부재 ${result.faults}회 · 적중 ${result.hits}회'),
        Text('부재율 ${(result.faultRate * 100).toStringAsFixed(1)}% · 적중률 ${(result.hitRate * 100).toStringAsFixed(1)}%'),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: result.faultRate, minHeight: 20,
          color: result.faults == best ? const Color(0xFF2563EB) : const Color(0xFF94A3B8), backgroundColor: const Color(0xFFE2E8F0))),
        const SizedBox(height: 12),
      ],
    ]));
  }
}
