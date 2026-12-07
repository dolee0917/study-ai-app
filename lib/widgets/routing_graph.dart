import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/shortest_path.dart';
import 'architecture_practice.dart';

class RoutingGraph extends StatelessWidget {
  const RoutingGraph({super.key, required this.count, required this.edges, this.current, this.active, this.path = const []});
  final int count;
  final List<GraphEdge> edges;
  final int? current;
  final GraphEdge? active;
  final List<int> path;
  @override
  Widget build(BuildContext context) => SizedBox(height: 280, width: double.infinity, child: CustomPaint(painter: _RoutingPainter(count, edges, current, active, path)));
}
class _RoutingPainter extends CustomPainter {
  _RoutingPainter(this.count, this.edges, this.current, this.active, this.path);
  final int count;
  final List<GraphEdge> edges;
  final int? current;
  final GraphEdge? active;
  final List<int> path;
  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - 42;
    final center = Offset(size.width/2, size.height/2);
    final points = [for (var i = 0; i < count; i++) center + Offset(math.cos(-math.pi/2 + i*2*math.pi/count)*radius, math.sin(-math.pi/2 + i*2*math.pi/count)*radius)];
    void text(String value, Offset center, {Color color = archNavy, bool white = false, double font = 13}) {
      final p = TextPainter(text: TextSpan(text: value, style: TextStyle(fontSize: font, color: color, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
      final pos = center - Offset(p.width/2, p.height/2);
      if (white) canvas.drawRect(pos & p.size, Paint()..color = Colors.white);
      p.paint(canvas, pos);
    }
    final labels = <Offset>[];
    for (final edge in edges) {
      final onPath = List.generate(math.max(0,path.length-1), (i) => {path[i],path[i+1]}).any((s) => s.contains(edge.a) && s.contains(edge.b));
      canvas.drawLine(points[edge.a], points[edge.b], Paint()..color = onPath ? archBlue : active == edge ? const Color(0xFFC2410C) : const Color(0xFFCBD5E1)..strokeWidth = onPath ? 4 : active == edge ? 3 : 2);
      final mid = (points[edge.a] + points[edge.b])/2;
      final choices = [for (final y in [0.0,-20.0,20.0,-40.0,40.0]) for (final x in [0.0,-20.0,20.0,-40.0,40.0]) mid + Offset(x,y)];
      final p = choices.firstWhere((p) => p.dx > 12 && p.dx < size.width-12 && p.dy > 12 && p.dy < size.height-12 && points.every((n) => (p-n).distance > 38) && labels.every((n) => (p-n).distance > 24), orElse: () => mid);
      labels.add(p); text('${edge.weight}', p, white: true);
    }
    for (var i = 0; i < count; i++) {
      final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: points[i], width: 48, height: 42), const Radius.circular(10));
      canvas.drawRRect(rect, Paint()..color = i == current ? archNavy : const Color(0xFFEAF2FF));
      canvas.drawRRect(rect, Paint()..color = archBlue..style = PaintingStyle.stroke..strokeWidth = 2);
      text(nodeName(i), points[i], color: i == current ? Colors.white : archNavy, font: 16);
    }
  }
  @override
  bool shouldRepaint(covariant _RoutingPainter oldDelegate) => oldDelegate.edges != edges || oldDelegate.current != current || oldDelegate.active != active || oldDelegate.path != path || oldDelegate.count != count;
}
