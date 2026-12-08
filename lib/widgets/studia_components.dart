import 'package:flutter/material.dart';
import '../theme/studia_theme.dart';

class StudiaCard extends StatelessWidget {
  const StudiaCard({super.key, required this.child, this.padding = const EdgeInsets.all(StudiaSpacing.cardPadding), this.backgroundColor = StudiaColors.surface});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: padding, decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(StudiaSpacing.cardRadius), border: Border.all(color: StudiaColors.border)), child: child);
}

class StudiaSectionTitle extends StatelessWidget {
  const StudiaSectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.titleMedium);
}

abstract final class StudiaButtonStyles {
  static ButtonStyle get primary => FilledButton.styleFrom(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white, minimumSize: const Size(48, StudiaSpacing.buttonHeight), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StudiaSpacing.buttonRadius)));
  static ButtonStyle get secondary => OutlinedButton.styleFrom(foregroundColor: StudiaColors.accent, minimumSize: const Size(48, StudiaSpacing.minTouchSize), side: const BorderSide(color: StudiaColors.accent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StudiaSpacing.buttonRadius)));
  static ButtonStyle get ai => FilledButton.styleFrom(backgroundColor: StudiaColors.accent, foregroundColor: Colors.white, minimumSize: const Size(48, StudiaSpacing.buttonHeight), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StudiaSpacing.buttonRadius)));
}

class StudiaStatus extends StatelessWidget {
  const StudiaStatus({super.key, required this.message, this.color = StudiaColors.textSecondary, this.icon});
  final String message;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, color: color, size: 20), const SizedBox(width: 8)], Flexible(child: Text(message, style: TextStyle(color: color)))]);
}

class StudiaEmpty extends StatelessWidget {
  const StudiaEmpty({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(StudiaSpacing.pagePadding), child: StudiaStatus(message: message, icon: Icons.inbox_outlined)));
}

class StudiaLoading extends StatelessWidget {
  const StudiaLoading({super.key, this.message = '불러오는 중입니다.'});
  final String message;
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const CircularProgressIndicator(), const SizedBox(height: StudiaSpacing.itemGap), Text(message)]));
}

class StudiaError extends StatelessWidget {
  const StudiaError({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [StudiaStatus(message: message, icon: Icons.error_outline, color: StudiaColors.error), if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('다시 시도'))]);
}

class StudiaProgress extends StatelessWidget {
  const StudiaProgress({super.key, required this.value, this.label});
  final double? value;
  final String? label;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (label != null) ...[Text(label!), const SizedBox(height: StudiaSpacing.textGap)], LinearProgressIndicator(value: value)]);
}
