import 'package:flutter/material.dart';
import '../theme/studia_theme.dart';

import 'exam_management_screen.dart';
import 'wrong_answer_screen.dart';

class ReviewSelectionScreen extends StatelessWidget {
  const ReviewSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StudiaColors.background,
      appBar: AppBar(title: const Text('복습하기'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _reviewCard(
              context,
              title: '맞춤 복습',
              subtitle: '시험 일정에 맞춰 복습해요',
              icon: Icons.tune_rounded,
              color: StudiaColors.paleBlue,
              destination: const ExamManagementScreen(),
            ),
            const SizedBox(height: 16),
            _reviewCard(
              context,
              title: '취약 문제 집중 복습',
              subtitle: '틀린 문제를 다시 풀어봐요',
              icon: Icons.refresh_rounded,
              color: StudiaColors.paleBlue,
              destination: const WrongAnswerScreen(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reviewCard(BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Widget destination,
  }) {
    return Material(
      color: StudiaColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: StudiaColors.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context, MaterialPageRoute<void>(builder: (_) => destination)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: StudiaColors.accent, size: 24)),
              const SizedBox(width: 16),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16,
                    fontWeight: FontWeight.w600, color: StudiaColors.textPrimary)),
                  const SizedBox(height: 6),
                  Text(subtitle, style: const TextStyle(color: StudiaColors.textSecondary, fontSize: 13)),
                ],
              )),
              const Icon(Icons.chevron_right, color: Color(0xFF2563EB)),
            ],
          ),
        ),
      ),
    );
  }
}
