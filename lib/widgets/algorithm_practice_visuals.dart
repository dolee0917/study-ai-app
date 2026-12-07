import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/sorting_practice.dart';
import '../models/search_practice.dart';
import '../models/shortest_path.dart';
import 'architecture_practice.dart';

class SortBars extends StatefulWidget {
  const SortBars({super.key, required this.step});
  final SortStep step;
  @override
  State<SortBars> createState() => _SortBarsState();
}
class _SortBarsState extends State<SortBars> {
  final controller = ScrollController();
  void follow() { WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !controller.hasClients) return;
    final active = widget.step.changed.isNotEmpty ? widget.step.changed.first : widget.step.compared.isNotEmpty ? widget.step.compared.first : 0;
    controller.jumpTo((active * 48.0 - controller.position.viewportDimension / 2).clamp(0.0, controller.position.maxScrollExtent));
  }); }
  @override
  void initState() { super.initState(); follow(); }
  @override
  void didUpdateWidget(covariant SortBars oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.step != widget.step) follow(); }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SingleChildScrollView(controller: controller, scrollDirection: Axis.horizontal,
    child: CustomPaint(size: Size(widget.step.values.length * 48.0, 220), painter: _SortPainter(widget.step)));
}
class _SortPainter extends CustomPainter {
  _SortPainter(this.step);
  final SortStep step;
  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = step.values.whereType<int>().fold<int>(1, (v, x) => math.max(v, x.abs()));
    const baseline = 110.0;
    canvas.drawLine(const Offset(0, baseline), Offset(size.width, baseline), Paint()..color = const Color(0xFFCBD5E1));
    for (var i = 0; i < step.values.length; i++) {
      final value = step.values[i];
      final color = step.changed.contains(i) ? const Color(0xFFC2410C) : step.compared.contains(i) ? archBlue : step.fixed.contains(i) ? const Color(0xFF15803D) : const Color(0xFFCBD5E1);
      if (value != null) {
        final h = value.abs() / maxValue * 66;
        final rect = Rect.fromLTWH(i * 48.0 + 8, value >= 0 ? baseline - h : baseline, 32, math.max(h, 1));
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(5)), Paint()..color = color);
      }
      void text(String value, double y, double font, FontWeight weight) {
        final t = TextPainter(text: TextSpan(text: value, style: TextStyle(color: archNavy, fontSize: font, fontWeight: weight)), textDirection: TextDirection.ltr)..layout(maxWidth: 46);
        t.paint(canvas, Offset(i*48.0 + (48-t.width)/2, y));
      }
      text(value?.toString() ?? '빈칸', value != null && value < 0 ? 182 : 7, 16, FontWeight.w700);
      text('$i', 202, 12, FontWeight.normal);
    }
  }
  @override
  bool shouldRepaint(covariant _SortPainter oldDelegate) => oldDelegate.step != step;
}

class SearchArray extends StatelessWidget {
  const SearchArray({super.key, required this.result, required this.step});
  final SearchResult result;
  final SearchStep step;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    for (var i = 0; i < result.values.length; i++) Padding(padding: const EdgeInsets.only(right: 4), child: Column(children: [
      SizedBox(width: 54, height: 48, child: Wrap(alignment: WrapAlignment.center, children: [
        if (result.algorithm == SearchAlgorithm.binary && i == step.low) const Text('L ', style: TextStyle(fontSize: 12)),
        if (result.algorithm == SearchAlgorithm.binary && i == step.mid) const Text('M ', style: TextStyle(fontSize: 12)),
        if (result.algorithm == SearchAlgorithm.binary && i == step.high) const Text('H', style: TextStyle(fontSize: 12)),
      ])),
      Container(width: 54, constraints: const BoxConstraints(minHeight: 48), alignment: Alignment.center,
        decoration: BoxDecoration(color: i == step.mid ? (step.relation == 0 ? const Color(0xFF15803D) : archBlue) :
          i >= step.low && i <= step.high ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
        child: Text('${result.values[i]}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: i == step.mid ? Colors.white : archNavy))),
      Text('$i', style: const TextStyle(fontSize: 12)),
      Container(width: 54, height: 3, color: i >= step.low && i <= step.high ? archBlue : Colors.transparent),
    ])),
  ]));
}

class GraphView extends StatelessWidget {
  const GraphView({super.key, required this.result, required this.step, this.showPath = false});
  final PathResult result;
  final PathStep step;
  final bool showPath;
  @override
  Widget build(BuildContext context) => SizedBox(height: 280, width: double.infinity,
    child: CustomPaint(painter: _GraphPainter(result, step, showPath)));
}
class _GraphPainter extends CustomPainter {
  _GraphPainter(this.result, this.step, this.showPath);
  final PathResult result;
  final PathStep step;
  final bool showPath;
  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - 40;
    final center = Offset(size.width/2, size.height/2);
    final points = [for (var i = 0; i < result.count; i++) center + Offset(math.cos(-math.pi/2 + i*2*math.pi/result.count)*radius, math.sin(-math.pi/2 + i*2*math.pi/result.count)*radius)];
    void label(String text, Offset point, {double font = 13, Color color = archNavy, bool background = false}) {
      final t = TextPainter(text: TextSpan(text: text, style: TextStyle(color: color, fontSize: font, fontWeight: FontWeight.w600)), textDirection: TextDirection.ltr)..layout();
      final pos = point - Offset(t.width/2,t.height/2);
      if (background) canvas.drawRect(pos & t.size, Paint()..color = Colors.white);
      t.paint(canvas, pos);
    }
    final labels = <Offset>[];
    for (final edge in result.edges) {
      final pathEdge = showPath && List.generate(math.max(0, result.path.length - 1), (i) => {result.path[i],result.path[i+1]}).any((s) => s.contains(edge.a) && s.contains(edge.b));
      final active = !showPath && step.edge == edge;
      canvas.drawLine(points[edge.a], points[edge.b], Paint()..color = pathEdge ? archBlue : active ? const Color(0xFFC2410C) : const Color(0xFFCBD5E1)..strokeWidth = pathEdge ? 4 : active ? 3 : 2);
      final middle = (points[edge.a] + points[edge.b])/2;
      final candidates = [for (final dy in [0.0, -18.0, 18.0, -36.0, 36.0, -54.0, 54.0]) for (final dx in [0.0, -18.0, 18.0, -36.0, 36.0]) middle + Offset(dx, dy)];
      final chosen = candidates.firstWhere((p) => p.dx >= 12 && p.dx <= size.width - 12 && p.dy >= 12 && p.dy <= size.height - 12 &&
        points.every((n) => (p-n).distance > 35) && labels.every((n) => (p-n).distance > 24), orElse: () => middle);
      labels.add(chosen);
      label('${edge.weight}', chosen, background: true);
    }
    for (var i = 0; i < result.count; i++) {
      final current = !showPath && i == step.current;
      canvas.drawCircle(points[i], 22, Paint()..color = current ? archBlue : step.settled.contains(i) ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9));
      if (step.settled.contains(i) && !current) canvas.drawCircle(points[i], 22, Paint()..color = const Color(0xFF15803D)..style = PaintingStyle.stroke..strokeWidth = 2);
      label(nodeName(i), points[i], font: 16, color: current ? Colors.white : archNavy);
      if (i == result.start || i == result.destination) label(i == result.start && i == result.destination ? '출발·도착' : i == result.start ? '출발' : '도착', points[i] + const Offset(0, 34), font: 11);
    }
  }
  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) => result != oldDelegate.result || step != oldDelegate.step || showPath != oldDelegate.showPath;
}
