import 'study_session.dart';
import 'package:flutter/material.dart';
import '../models/self_assessment.dart';
import '../services/study_storage.dart';
import 'wrong_answer_retry_screen.dart';
import '../services/question_identity.dart';


class WrongAnswerScreen extends StatefulWidget {
  final String? subjectId;
  final String? semesterCode;

  const WrongAnswerScreen({
    super.key,
    this.subjectId,
    this.semesterCode,
  });


  @override
  State<WrongAnswerScreen> createState() =>
      _WrongAnswerScreenState();
}

class _WrongAnswerScreenState extends State<WrongAnswerScreen> with StudySession<WrongAnswerScreen> {
  late Future<List<Map<String, dynamic>>> wrongAnswersFuture;

    String formatStudyDateTime(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return '날짜 정보 없음';
    }

    final dateTime = DateTime.tryParse(value.toString());

    if (dateTime == null) {
      return '날짜 정보 없음';
    }

    final localTime = dateTime.toLocal();

    String twoDigits(int number) =>
        number.toString().padLeft(2, '0');

    return '${localTime.year}.'
        '${twoDigits(localTime.month)}.'
        '${twoDigits(localTime.day)} '
        '${twoDigits(localTime.hour)}:'
        '${twoDigits(localTime.minute)}';
  }

  @override
  void initState() {
    super.initState();
    wrongAnswersFuture = loadWrongAnswers();
  }

  // 저장된 복습 결과에서 오답만 추출
  Future<List<Map<String, dynamic>>> loadWrongAnswers() async {
    requireSession();
    final snapshot = await StudyStorage.questionIdentitySnapshot();
    requireSession();
    final analysis = await StudyStorage.getQuestionAnalysis();
    requireSession();
    final streaks = {for (final entry in analysis) entry['identityKey']: entry['consecutiveCorrect'] as int};
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final answer in snapshot.attempts) {
      if ((widget.subjectId != null && answer['subjectId'] != widget.subjectId) ||
          (widget.semesterCode != null && answer['semesterCode'] != widget.semesterCode)) {
        continue;
      }
      final identity = snapshot.index.resolve(answer);
      if (identity.status != IdentityStatus.resolved) continue;
      final isWrong = answer['type'] == 'short_answer'
          ? (SelfAssessment.parse(answer['selfAssessment'])?.isWeakAssessment ?? false)
          : answer['type'] == 'multiple_choice' && answer['isCorrect'] == false;
      if (isWrong) groups.putIfAbsent(identity.key!, () => []).add(answer);
    }
    final wrongAnswers = <Map<String, dynamic>>[];
    for (final group in groups.entries) {
      final answers = group.value;
      answers.sort((a, b) => (b['createdAt']?.toString() ?? '').compareTo(a['createdAt']?.toString() ?? ''));
      final latest = answers.first;
      if (latest['type'] == 'multiple_choice' && (streaks[group.key] ?? 0) >= 2) continue;
      final matching = snapshot.candidates.where((candidate) => snapshot.index.resolve(candidate).key == group.key).toList();
      wrongAnswers.add({...?matching.firstOrNull, ...latest});
    }
    return wrongAnswers;
  }




  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    return Scaffold(
      appBar: AppBar(
        title: const Text('오답 노트'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: wrongAnswersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Text('오답 기록을 불러오지 못했습니다.'),
              );
            }

            final wrongAnswers = snapshot.data ?? [];

            if (wrongAnswers.isEmpty) {
              return const Center(
                child: Text(
                  '저장된 오답이 없습니다.',
                  textAlign: TextAlign.center,
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: wrongAnswers.length,
              itemBuilder: (context, index) {
                final answer = wrongAnswers[index];
                final isShortAnswer = answer['type'] == 'short_answer';
                final assessment = SelfAssessment.parse(answer['selfAssessment']);
                final keyPoints = StudyStorage.normalizeKeyPoints(answer['keyPoints'], type: answer['type']);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          '오답 ${index + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF9185E8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(isShortAnswer
                            ? '주관식 자기평가: ${assessment?.displayName ?? '평가 기록 없음'}'
                            : '객관식 자동 채점: 오답',
                          style: TextStyle(color: isShortAnswer && assessment == SelfAssessment.partial
                              ? Colors.orange : Colors.red)),
                        const SizedBox(height: 8),
                        Text(
                          answer['question']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '내 답안: ${answer['userAnswer'] ?? ''}',
                          style: const TextStyle(
                            color: Colors.redAccent,
                          ),
                        ),
                        const SizedBox(height: 6),                       
                        Text(
                        '${isShortAnswer ? '모범 답안' : '정답'}: ${answer['correctAnswer'] ?? ''}',
                        style: const TextStyle(
                            color: Colors.green,
                        ),
                        ),

                        if (keyPoints.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Text('핵심 정답 요소', style: TextStyle(fontWeight: FontWeight.bold)),
                          for (final point in keyPoints) Text('• $point'),
                        ],

                        // AI가 생성한 문제 해설
                        if ((answer['explanation']?.toString() ?? '').isNotEmpty) ...[
                        const SizedBox(height: 12),

                        Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                            color: const Color(0xFFF3F0FF),
                            borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                const Text(
                                'AI 문제 해설',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6F63B5),
                                ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                answer['explanation'].toString(),
                                style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                ),
                                ),
                            ],
                            ),
                        ),
                        ],


                        const SizedBox(height: 12),
                        Text(
                          '학습 자료: ${answer['fileName']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 14,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Flexible(child: Text(
                              '풀이 일시: ${formatStudyDateTime(answer['createdAt'])}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            )),
                          ],
                        ),
                                                
                        const SizedBox(height: 16),

                        // 주관식과 보기가 저장된 객관식을 다시 풀 수 있다.
                        if (isShortAnswer || (answer['options'] is List &&
                            (answer['options'] as List).isNotEmpty))
                        SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(                            
                              onPressed: () async {
                                if (!sessionValid) return;
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => WrongAnswerRetryScreen(
                                      question: answer,
                                    ),
                                  ),
                                );

                                if (!sessionValid) return;

                                setState(() {
                                  wrongAnswersFuture = loadWrongAnswers();
                                });
                              },

                            icon: const Icon(Icons.refresh),
                            label: const Text('다시 풀기'),
                            ),
                        ),

                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
