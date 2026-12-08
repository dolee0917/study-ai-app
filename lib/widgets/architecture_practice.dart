import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/studia_theme.dart';
import 'practice_explanation_card.dart';

const archNavy = StudiaColors.primary, archBlue = StudiaColors.accent, archBg = StudiaColors.background, archBorder = StudiaColors.border;
const archTitle = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: archNavy);
final archButton = FilledButton.styleFrom(backgroundColor: archNavy, foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600));
InputDecoration archInput(String label) => InputDecoration(labelText: label, filled: true, fillColor: Colors.white,
  contentPadding: const EdgeInsets.all(14), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: archBorder)),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: archBorder)),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: archBlue, width: 2)));
Widget archCard(List<Widget> children) => Container(width: double.infinity, padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: archBorder)),
  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: children));
AppBar archAppBar(String title) => AppBar(title: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
  toolbarHeight: 56, backgroundColor: archNavy, foregroundColor: Colors.white);

class PracticeRunner extends StatefulWidget {
  const PracticeRunner({super.key, required this.title, required this.count, required this.stepBuilder, required this.resultBuilder});
  final String title;
  final int count;
  final Widget Function(BuildContext, int) stepBuilder;
  final WidgetBuilder resultBuilder;
  @override
  State<PracticeRunner> createState() => _PracticeRunnerState();
}
class _PracticeRunnerState extends State<PracticeRunner> {
  int index = 0, speed = 800;
  final explanationStore = PracticeExplanationStore();
  Timer? timer;
  void stop() { timer?.cancel(); timer = null; }
  @override
  void dispose() { stop(); super.dispose(); }
  void change(int value) { stop(); setState(() => index = value); }
  void play() {
    if (timer != null) { setState(stop); return; }
    if (index == widget.count - 1) return;
    setState(() { timer = Timer.periodic(Duration(milliseconds: speed), (_) {
      if (!mounted) { stop(); return; }
      setState(() { index++; if (index == widget.count - 1) stop(); });
    }); });
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar(widget.title),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [widget.stepBuilder(context, index)])),
    bottomNavigationBar: SafeArea(top: false, child: Container(color: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
          IconButton(tooltip: '처음으로', onPressed: () => change(0), icon: const Icon(Icons.first_page)),
          IconButton(tooltip: '이전 단계', onPressed: index > 0 ? () => change(index - 1) : null, icon: const Icon(Icons.chevron_left)),
          SizedBox(width: 52, height: 52, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: archNavy, padding: EdgeInsets.zero, shape: const CircleBorder()),
            onPressed: play, child: Icon(timer == null ? Icons.play_arrow : Icons.pause, semanticLabel: timer == null ? '재생' : '일시정지'))),
          IconButton(tooltip: '다음 단계', onPressed: index < widget.count - 1 ? () => change(index + 1) : null, icon: const Icon(Icons.chevron_right)),
          IconButton(tooltip: '마지막 단계', onPressed: () => change(widget.count - 1), icon: const Icon(Icons.last_page)),
          DropdownButton<int>(value: speed, items: const [DropdownMenuItem(value: 1500, child: Text('느리게')), DropdownMenuItem(value: 800, child: Text('보통')), DropdownMenuItem(value: 300, child: Text('빠르게'))],
            onChanged: (v) { if (v != null) { stop(); setState(() => speed = v); } }),
        ]),
        SizedBox(width: double.infinity, child: TextButton(onPressed: () { stop(); setState(() {}); Navigator.push(context, MaterialPageRoute<void>(builder: (context) => PracticeExplanationScope(store: explanationStore, child: Builder(builder: widget.resultBuilder)))); }, child: const Text('결과 확인'))),
      ]))));
}
