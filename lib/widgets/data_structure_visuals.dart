import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/data_structure_practice.dart';
import 'architecture_practice.dart';

class StructureVisual extends StatelessWidget {
  const StructureVisual({super.key, required this.state, this.active, this.operation, this.reason, this.visited = const [], this.path = const []});
  final Object state;
  final int? active;
  final String? operation;
  final String? reason;
  final List<int> visited;
  final List<int> path;
  @override
  Widget build(BuildContext context) {
    final value = state;
    if (value is StackState) {
      return Column(children: [for (var i = value.capacity - 1; i >= 0; i--) Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 112, height: 44, margin: const EdgeInsets.symmetric(vertical: 2), alignment: Alignment.center,
          decoration: BoxDecoration(color: i == active ? (operation == 'Pop' ? const Color(0xFFC2410C) : archBlue) : i < value.values.length ? const Color(0xFFEAF2FF) : Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: i == active ? archNavy : const Color(0xFFBFDBFE), width: i == active ? 2 : 1)),
          child: Text(i < value.values.length ? '${value.values[i]}' : '', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: i == active ? Colors.white : archNavy))),
        SizedBox(width: 70, child: Text(i == value.top ? '← TOP' : '')),
      ]), Text('TOP ${value.top} · 크기 ${value.values.length} / ${value.capacity}')]);
    }
    if (value is QueueState) {
      if (value.mode == QueueMode.circular) {
        return Column(children: [SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: math.max(260, value.capacity * 45.0), height: math.max(240, value.capacity * 32.0), child: CustomPaint(painter: _QueuePainter(value)))),
          Text('Front(다음 삭제) ${value.front} · Rear(다음 삽입) ${value.rear} · count ${value.count}'), Text('논리적 FIFO: ${value.logical.join(', ')}')]);
      }
      final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
      final slotWidth = 56.0 * textScale;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (var i = 0; i < value.capacity; i++) SizedBox(width: slotWidth + 6, child: Column(children: [Container(width: slotWidth + 6, constraints: BoxConstraints(minHeight: 56 * textScale), padding: const EdgeInsets.symmetric(vertical: 6), margin: const EdgeInsets.only(right: 6), decoration: BoxDecoration(color: i < value.front ? const Color(0xFFF1F5F9) : const Color(0xFFEAF2FF), border: Border.all(color: archBorder), borderRadius: BorderRadius.circular(8)),
          child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [Text('$i', style: const TextStyle(fontSize: 12)), Text('${value.slots[i] ?? '–'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))])),
          if (i == value.front) const Text('↑ Front', style: TextStyle(fontSize: 11)),
          if (i == value.rear) const Text('↑ Rear', style: TextStyle(fontSize: 11)),
        ])),
        if (value.rear == value.capacity || value.front == value.capacity) SizedBox(width: 70, child: Column(children: [const Text('배열 끝'), if (value.front == value.capacity) const Text('↑ Front'), if (value.rear == value.capacity) const Text('↑ Rear')])),
      ])), Text('Front(다음 삭제) ${value.front} · Rear(다음 삽입) ${value.rear}${value.rear == value.capacity ? ' (배열 끝)' : ''}'),
        Text('논리적 FIFO: ${value.logical.join(', ')}'), const Text('앞의 삭제된 공간은 초기화 전 재사용할 수 없습니다.')]);
    }
    if (value is LinkedState) {
      return _LinkedVisual(state: value, active: active, operation: operation, reason: reason);
    }
    if (value is TreeState) {
      final count = value.count;
      int depth(TreeNode? node) => node == null ? 0 : 1 + math.max(depth(node.left), depth(node.right));
      return SingleChildScrollView(scrollDirection: Axis.horizontal, child: SingleChildScrollView(scrollDirection: Axis.vertical,
        child: SizedBox(width: math.max(280, count * 70.0), height: math.max(130, depth(value.root) * 76.0 + 30), child: CustomPaint(painter: _TreePainter(value.root, active, visited, path, operation, reason)))));
    }
    return const SizedBox.shrink();
  }
}
class _LinkedVisual extends StatefulWidget {
  const _LinkedVisual({required this.state, required this.active, required this.operation, required this.reason});
  final LinkedState state;
  final int? active;
  final String? operation, reason;
  @override
  State<_LinkedVisual> createState() => _LinkedVisualState();
}
class _LinkedVisualState extends State<_LinkedVisual> {
  final controller = ScrollController();
  void follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && controller.hasClients && widget.active != null) controller.jumpTo((widget.active! * 120.0).clamp(0.0, controller.position.maxScrollExtent));
  });
  @override
  void initState() { super.initState(); follow(); }
  @override
  void didUpdateWidget(covariant _LinkedVisual oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.active != widget.active || oldWidget.state != widget.state) follow(); }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SingleChildScrollView(controller: controller, scrollDirection: Axis.horizontal, child: Row(children: [const Text('Head → '),
    for (var i = 0; i < widget.state.nodes.length; i++) ...[
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: i == widget.active ?
        (widget.operation == '인덱스 삭제' ? const Color(0xFFC2410C) : widget.reason?.contains('삽입하고') == true ? const Color(0xFF15803D) : archBlue) : const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFBFDBFE))),
        child: Text('${widget.state.nodes[i].value}  │ →', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: i == widget.active ? Colors.white : archNavy))),
      Icon(Icons.arrow_forward, color: i == widget.active ? archBlue : const Color(0xFF94A3B8), size: i == widget.active ? 26 : 24, weight: i == widget.active ? 700 : 400),
    ], const Text('NULL')]));
}
class _QueuePainter extends CustomPainter {
  _QueuePainter(this.state);
  final QueueState state;
  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height)/2 - 55, center = Offset(size.width/2,size.height/2);
    void text(String s, Offset p, Color color) { final t = TextPainter(text: TextSpan(text: s, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout(); t.paint(canvas, p - Offset(t.width/2,t.height/2)); }
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFBFDBFE)..style = PaintingStyle.stroke..strokeWidth = 2);
    final arrow = Path()..moveTo(center.dx + radius - 6, center.dy - 8)..lineTo(center.dx + radius, center.dy)..lineTo(center.dx + radius + 5, center.dy - 8);
    canvas.drawPath(arrow, Paint()..color = archBlue..strokeWidth = 2..style = PaintingStyle.stroke);
    for (var i = 0; i < state.capacity; i++) {
      final angle = -math.pi/2 + i*2*math.pi/state.capacity;
      final p = center + Offset(math.cos(angle)*radius, math.sin(angle)*radius);
      canvas.drawCircle(p, 22, Paint()..color = state.slots[i] == null ? Colors.white : const Color(0xFFEAF2FF));
      canvas.drawCircle(p, 22, Paint()..color = archBlue..style = PaintingStyle.stroke);
      text('${state.slots[i] ?? '–'}', p, archNavy); text('$i', p + const Offset(0,32), archNavy);
      if (i == state.front) text('F', p + const Offset(-28,-24), archBlue);
      if (i == state.rear) text('R', p + const Offset(28,-24), const Color(0xFFC2410C));
    }
  }
  @override
  bool shouldRepaint(covariant _QueuePainter oldDelegate) => state != oldDelegate.state;
}
class _TreePainter extends CustomPainter {
  _TreePainter(this.root, this.active, this.visited, this.path, this.operation, this.reason);
  final TreeNode? root;
  final int? active;
  final List<int> visited;
  final List<int> path;
  final String? operation, reason;
  @override
  void paint(Canvas canvas, Size size) {
    final positions = <TreeNode, Offset>{}; var column = 0;
    void layout(TreeNode? n, int depth) { if (n == null) return; layout(n.left, depth+1); positions[n] = Offset(35 + column++ * 70.0, 35 + depth*76.0); layout(n.right, depth+1); }
    layout(root, 0);
    for (final n in positions.keys) { for (final child in [n.left,n.right]) { if (child != null) {
      final parentIndex = path.indexOf(n.value);
      final highlighted = parentIndex >= 0 && parentIndex + 1 < path.length && path[parentIndex + 1] == child.value;
      canvas.drawLine(positions[n]!, positions[child]!, Paint()..color = highlighted ? archBlue : const Color(0xFF94A3B8)..strokeWidth = highlighted ? 3 : 2);
    } } }
    for (final e in positions.entries) {
      final activeColor = operation == '삭제' ? const Color(0xFFC2410C) : reason?.contains('찾았습니다') == true ? const Color(0xFF15803D) : archBlue;
      canvas.drawCircle(e.value, 22, Paint()..color = e.key.value == active ? activeColor : const Color(0xFFEAF2FF));
      final t = TextPainter(text: TextSpan(text: '${e.key.value}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: e.key.value == active ? Colors.white : archNavy)), textDirection: TextDirection.ltr)..layout(); t.paint(canvas, e.value - Offset(t.width/2,t.height/2));
      final order = visited.indexOf(e.key.value);
      if (order >= 0 && operation?.endsWith('순회') == true) { final label = TextPainter(text: TextSpan(text: '${order+1}', style: const TextStyle(fontSize: 12, color: archBlue, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout(); label.paint(canvas, e.value + const Offset(20,-30)); }
    }
  }
  @override
  bool shouldRepaint(covariant _TreePainter oldDelegate) => root != oldDelegate.root || active != oldDelegate.active || visited != oldDelegate.visited || path != oldDelegate.path || reason != oldDelegate.reason || operation != oldDelegate.operation;
}
