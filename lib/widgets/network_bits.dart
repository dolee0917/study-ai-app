import 'package:flutter/material.dart';
import 'architecture_practice.dart';

class NetworkBits extends StatelessWidget {
  const NetworkBits({super.key, required this.bits, this.networkLength, this.highlightStart, this.highlightLength = 0,
    this.crcStart, this.onTap, this.changed = const {}});
  final String bits;
  final int? networkLength, highlightStart, crcStart;
  final int highlightLength;
  final void Function(int)? onTap;
  final Set<int> changed;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (networkLength != null) Row(children: [for (var i = 1; i <= 4; i++) SizedBox(width: 8 * 33.0 + (i < 4 ? 12 : 0), child: Text('옥텟 $i', style: const TextStyle(fontSize: 13)))]),
    Row(children: [
    for (var i = 0; i < bits.length; i++) ...[
      if (networkLength != null && i > 0 && i % 8 == 0) const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text('·')),
      Container(margin: const EdgeInsets.only(right: 3), constraints: BoxConstraints(minWidth: onTap == null ? 30 : 48, minHeight: onTap == null ? 38 : 48),
        decoration: BoxDecoration(color: changed.contains(i) ? const Color(0xFFFEE2E2) : crcStart != null && i >= crcStart! ? archBlue :
          networkLength != null ? (i < networkLength! ? archBlue : const Color(0xFFFFEDD5)) : const Color(0xFFEAF2FF),
          borderRadius: BorderRadius.circular(4), border: highlightStart != null && i >= highlightStart! && i < highlightStart! + highlightLength ? Border.all(color: archNavy, width: 2) : null),
        child: InkWell(key: onTap == null ? null : ValueKey('receive-bit-$i'), onTap: onTap == null ? null : () => onTap!(i), child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(bits[i], style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'monospace',
            color: changed.contains(i) ? const Color(0xFFB91C1C) : (networkLength != null && i < networkLength!) || (crcStart != null && i >= crcStart!) ? Colors.white : const Color(0xFF9A3412))),
          if (changed.contains(i)) const Icon(Icons.error_outline, color: Color(0xFFB91C1C), size: 14),
        ]))),
      ),
    ]
    ])]));
}
