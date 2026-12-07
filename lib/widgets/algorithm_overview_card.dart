
import 'package:flutter/material.dart';

class AlgorithmOverviewCard extends StatelessWidget {
  final String name;
  final String fullName;
  final String koreanName;
  final String category;
  final String definition;
  final String principle;
  final String advantage;
  final String limitation;
  final Widget? illustration;

  const AlgorithmOverviewCard({
    super.key,
    required this.name,
    required this.fullName,
    required this.koreanName,
    required this.category,
    required this.definition,
    required this.principle,
    required this.advantage,
    required this.limitation,
    this.illustration,
  });

  static const navy = Color(0xFF0B1F3B);
  static const blue = Color(0xFF2563EB);
  static const background = Color(0xFFEAF2FF);
  static const border = Color(0xFFBFDBFE);
  static const bodyColor = Color(0xFF334155);

  static const headingStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: navy,
    height: 1.4,
  );

  static const bodyStyle = TextStyle(
    fontSize: 15,
    color: bodyColor,
    height: 1.65,
  );

  Widget section(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: headingStyle),
        const SizedBox(height: 6),
        Text(content, style: bodyStyle),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: blue,
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                '알고리즘 개념',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            name,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: navy,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fullName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: bodyColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            koreanName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              category,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: blue,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: border),
          const SizedBox(height: 8),
          section('정의', definition),
          const SizedBox(height: 16),
          const Text(
            '핵심 동작 원리',
            style: headingStyle,
          ),
          if (illustration != null) ...[
            const SizedBox(height: 12),
            illustration!,
          ],
          const SizedBox(height: 8),
          Text(principle, style: bodyStyle),
          const SizedBox(height: 12),
          const Divider(color: border),
          Material(
            color: Colors.transparent,
            child: Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
            ),
            child: ExpansionTile(
              key: ValueKey(name),
              tilePadding: EdgeInsets.zero,
              childrenPadding:
                  const EdgeInsets.only(bottom: 8),
              iconColor: blue,
              collapsedIconColor: blue,
              title: const Text(
                '장점 및 주의사항',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: blue,
                ),
              ),
              children: [
                section('장점', advantage),
                const SizedBox(height: 12),
                section('주의사항', limitation),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}
