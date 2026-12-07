import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/cpu_scheduling.dart';

const processColors = <Color>[
  Color(0xFF2563EB), Color(0xFF0D9488), Color(0xFF7C3AED),
  Color(0xFFC2410C), Color(0xFF0891B2), Color(0xFFBE185D),
  Color(0xFF4D7C0F), Color(0xFF4338CA), Color(0xFFB45309), Color(0xFF475569),
];

Color processColor(List<String> ids, String id) {
  final index = ids.indexOf(id);
  return index < 0 ? const Color(0xFF64748B) : processColors[index % processColors.length];
}

/// Actual execution intervals, clipped to the displayed simulation time.
List<CpuStep> visibleTimelineSteps(CpuResult result, int currentTime) =>
    result.steps.where((step) => step.start < currentTime).toList(growable: false);

class ProcessTimeline extends StatefulWidget {
  const ProcessTimeline({super.key, required this.result, required this.currentTime,
    this.totalTime, this.controller, this.autoScroll = true});
  final CpuResult result;
  final int currentTime;
  final int? totalTime;
  final ScrollController? controller;
  final bool autoScroll;
  @override
  State<ProcessTimeline> createState() => _ProcessTimelineState();
}

class _ProcessTimelineState extends State<ProcessTimeline> {
  late ScrollController _controller;
  bool _owned = false;
  void _configure() { _owned = widget.controller == null; _controller = widget.controller ?? ScrollController(); }
  @override
  void initState() { super.initState(); _configure(); _scrollToTime(); }
  @override
  void didUpdateWidget(covariant ProcessTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) { if (_owned) _controller.dispose(); _configure(); }
    if (oldWidget.currentTime != widget.currentTime || oldWidget.result != widget.result) _scrollToTime();
  }
  void _scrollToTime() {
    if (!widget.autoScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      final target = (widget.currentTime * 32.0 - position.viewportDimension / 2)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      _controller.jumpTo(target);
    });
  }
  @override
  void dispose() { if (_owned) _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final ids = widget.result.metrics.map((m) => m.process.id).toList(growable: false);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final rowHeight = 36.0 * scale;
    final headerHeight = 26.0 * scale;
    final labelWidth = (60.0 * scale).clamp(60.0, 120.0);
    final height = headerHeight + (ids.length + 1) * rowHeight;
    final total = math.max(widget.totalTime ?? widget.result.finish, widget.result.finish);
    return Semantics(label: '프로세스별 실행 타임라인, 현재 시간 ${widget.currentTime}', child: Row(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: labelWidth, height: height, child: Column(children: [
          SizedBox(height: headerHeight),
          for (final id in ids) SizedBox(height: rowHeight, child: Align(alignment: Alignment.centerLeft,
            child: Text(id, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                color: processColor(ids, id))))),
          SizedBox(height: rowHeight, child: const Align(alignment: Alignment.centerLeft,
            child: Text('유휴', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF64748B))))),
        ])),
        Expanded(child: SingleChildScrollView(controller: _controller, scrollDirection: Axis.horizontal,
          child: CustomPaint(size: Size(total * 32.0 + 24, height), painter: ProcessTimelinePainter(
            result: widget.result, currentTime: widget.currentTime, totalTime: total,
            rowHeight: rowHeight, headerHeight: headerHeight, textScale: scale)))),
      ]));
  }
}

class ProcessTimelinePainter extends CustomPainter {
  ProcessTimelinePainter({required this.result, required this.currentTime, required this.totalTime,
    required this.rowHeight, required this.headerHeight, required this.textScale});
  final CpuResult result;
  final int currentTime, totalTime;
  final double rowHeight, headerHeight, textScale;
  @override
  void paint(Canvas canvas, Size size) {
    final ids = result.metrics.map((m) => m.process.id).toList(growable: false);
    final grid = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1;
    final rowLine = Paint()..color = const Color(0xFFE2E8F0)..strokeWidth = 1;
    final tickEvery = totalTime >= 100 ? 4 : totalTime >= 10 ? 2 : 1;
    for (var t = 0; t <= totalTime; t++) {
      final x = t * 32.0;
      for (double y = headerHeight; y < size.height; y += 7) {
        canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 3, size.height)), grid);
      }
      if (t % tickEvery == 0 || t == totalTime) {
        final tp = TextPainter(text: TextSpan(text: '$t', style: TextStyle(fontSize: 12 * textScale, color: const Color(0xFF64748B))), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset(x, 0));
      }
    }
    for (var i = 0; i <= ids.length + 1; i++) {
      final y = headerHeight + i * rowHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rowLine);
    }
    for (final step in visibleTimelineSteps(result, currentTime)) {
      final index = step.running == null ? ids.length : ids.indexOf(step.running!);
      if (index < 0) continue;
      final left = step.start * 32.0;
      final right = math.min(step.end, currentTime) * 32.0;
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(left + 1, headerHeight + index * rowHeight + (rowHeight - 26) / 2,
        math.max(0, right - left - 2), 26), const Radius.circular(3));
      canvas.drawRRect(rect, Paint()..color = step.running == null ? const Color(0xFF94A3B8) : processColor(ids, step.running!));
      if (step.end == currentTime) canvas.drawRRect(rect, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0xFF0B1F3B));
    }
    canvas.drawLine(Offset(currentTime * 32.0, headerHeight), Offset(currentTime * 32.0, size.height),
      Paint()..color = const Color(0xFF2563EB)..strokeWidth = 2);
  }
  @override
  bool shouldRepaint(covariant ProcessTimelinePainter oldDelegate) =>
      result != oldDelegate.result || currentTime != oldDelegate.currentTime || totalTime != oldDelegate.totalTime ||
      rowHeight != oldDelegate.rowHeight || headerHeight != oldDelegate.headerHeight || textScale != oldDelegate.textScale;
}
