import 'package:flutter/material.dart';
import '../models/self_assessment.dart';
import '../services/study_storage.dart';
import '../theme/studia_theme.dart';
import 'quiz_screen.dart';
import 'study_session.dart';

List<Map<String, dynamic>> restoreQuizQuestions(
  List<dynamic> answers,
) {
  return answers.map((item) {
    final answer = Map<String, dynamic>.from(item as Map);

    final options = answer['options'];

    final savedType = answer['type']?.toString();

    final type = savedType == 'multiple_choice' ||
            savedType == 'short_answer'
        ? savedType!
        : options is List && options.isNotEmpty
            ? 'multiple_choice'
            : 'short_answer';

    return <String, dynamic>{
      'question': answer['question']?.toString() ?? '',
      'type': type,
      'options': options is List ? List<dynamic>.from(options) : [],
      'answer': answer['correctAnswer']?.toString() ?? '',
      'explanation': answer['explanation']?.toString() ?? '',
      'keyPoints': StudyStorage.normalizeKeyPoints(answer['keyPoints'], type: type),
      for (final key in ['questionId', 'noteId', 'concept', 'subConcept', 'difficulty'])
        if (answer.containsKey(key)) key: answer[key],
    };
  }).toList();
}

class QuizHistoryDetailScreen extends StatefulWidget {
  const QuizHistoryDetailScreen({
    super.key,
    required this.result,
  });

  final Map<String, dynamic> result;

  @override
  State<QuizHistoryDetailScreen> createState() => _QuizHistoryDetailScreenState();
}

class _QuizHistoryDetailScreenState extends State<QuizHistoryDetailScreen>
    with StudySession<QuizHistoryDetailScreen> {
  @override
  Widget build(BuildContext context) {
    if (!sessionValid || widget.result['userId'] != sessionUid) {
      return sessionExpired();
    }
    final result = widget.result;
    final fileName =
        result['fileName']?.toString() ?? '복습 문제';

    final answers =
        (result['answers'] as List<dynamic>? ?? []);

    return Scaffold(
      appBar: AppBar(
        title: const Text('문제 풀이 상세 기록'),
        centerTitle: true,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
            onPressed: answers.isEmpty
                ? null
                : () {
                    if (!sessionValid || result['userId'] != sessionUid) return;
                    final questions = restoreQuizQuestions(answers);

                    Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => QuizScreen(
                        questions: questions,
                        fileName:
                            result['fileName']?.toString() ?? '복습 문제',
                        subjectId: result['subjectId'] as String?,
                        semesterCode: result['semesterCode'] as String?,
                        ),
                    ),
                    );
                },
            icon: const Icon(Icons.replay),
            label: const Text('전체 문제 다시 풀기'),
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            ),
        ),
        ),
      body: answers.isEmpty
                ? ListView(padding: const EdgeInsets.all(16), children: [
                    Text(fileName, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 24),
                    const Center(child: Text('저장된 문제 기록이 없습니다.')),
                  ])
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: answers.length + 1,
                    itemBuilder: (context, index) {
                        if (index == 0) { return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(fileName, style: Theme.of(context).textTheme.titleLarge),
                        ); }
                        index -= 1;
                        final answer = Map<String, dynamic>.from(
                        answers[index] as Map,
                        );

                        final question =
                            answer['question']?.toString() ?? '문제 내용 없음';

                        final userAnswer =
                            answer['userAnswer']?.toString() ?? '답안 없음';

                        final correctAnswer =
                            answer['correctAnswer']?.toString() ?? '정답 정보 없음';

                        final explanation =
                            answer['explanation']?.toString() ?? '';

                        final bool? isCorrect = answer['isCorrect'] is bool
                            ? answer['isCorrect'] as bool
                            : null;
                        final savedType = answer['type'];
                        final isMultipleChoice = savedType == 'multiple_choice' ||
                            (savedType != 'short_answer' && answer['options'] is List &&
                                (answer['options'] as List).isNotEmpty);
                        final keyPoints = StudyStorage.normalizeKeyPoints(
                          answer['keyPoints'], type: isMultipleChoice ? 'multiple_choice' : 'short_answer');
                        final assessment = isMultipleChoice
                            ? null
                            : SelfAssessment.parse(answer['selfAssessment']);
                        final assessmentColor = switch (assessment) {
                          SelfAssessment.correct => StudiaColors.success,
                          SelfAssessment.partial => StudiaColors.warning,
                          SelfAssessment.incorrect => StudiaColors.error,
                          null => StudiaColors.textSecondary,
                        };

                        return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Text(
                                '문제 ${index + 1}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2563EB),
                                ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                question,
                                style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(height: 16),

                                Text(
                                '내가 제출한 답: $userAnswer',
                                style: const TextStyle(fontSize: 14),
                                ),

                                const SizedBox(height: 8),

                                Text(
                                '정답: $correctAnswer',
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                ),
                                ),

                                if (keyPoints.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  const Text('핵심 정답 요소', style: TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 6),
                                  for (final point in keyPoints) Text('• $point'),
                                ],
                                const SizedBox(height: 8),

                                if (isMultipleChoice && isCorrect != null)
                                Row(
                                    children: [
                                    Icon(
                                        isCorrect ? Icons.check_circle : Icons.cancel,
                                        color: isCorrect ? StudiaColors.success : StudiaColors.error,
                                        size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(child: Text(
                                        isCorrect ? '객관식 자동 채점: 정답입니다.' : '객관식 자동 채점: 오답입니다.',
                                    )),
                                    ],
                                ),

                                if (!isMultipleChoice)
                                  Text(
                                    '주관식 자기평가: ${assessment?.displayName ?? '평가 기록 없음'}',
                                    style: TextStyle(color: assessmentColor),
                                  ),
                                if (isMultipleChoice && isCorrect == null)
                                  const Text('객관식 자동 채점: 평가 기록 없음',
                                    style: TextStyle(color: Colors.grey)),

                                if (explanation.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),
                                const Text(
                                    '문제 해설',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                Text(explanation),
                                ],
                            ],
                            ),
                        ),
                        );
                    },
                    ),
    );
  }
}
