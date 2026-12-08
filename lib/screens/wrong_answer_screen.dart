import 'study_session.dart';
import 'package:flutter/material.dart';
import '../models/self_assessment.dart';
import '../services/study_storage.dart';
import 'wrong_answer_retry_screen.dart';
import '../services/question_identity.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';


class WrongAnswerScreen extends StatefulWidget {
  final bool embedded;
  final int refreshRevision;
  final VoidCallback? onDataChanged;
  final String? subjectId;
  final String? semesterCode;

  const WrongAnswerScreen({
    super.key,
    this.embedded = false,
    this.refreshRevision = 0,
    this.onDataChanged,
    this.subjectId,
    this.semesterCode,
  });


  @override
  State<WrongAnswerScreen> createState() =>
      _WrongAnswerScreenState();
}

class _WrongAnswerScreenState extends State<WrongAnswerScreen> with StudySession<WrongAnswerScreen> {
  late Future<List<Map<String, dynamic>>> wrongAnswersFuture;
  late Future<Map<String, dynamic>> statsFuture;

  Future<Map<String, dynamic>> _loadStats() async {
    try {
      final questions = (await StudyStorage.getQuestionAnalysis()).where((q) =>
          (widget.subjectId == null || q['subjectId'] == widget.subjectId) &&
          (widget.semesterCode == null || q['semesterCode'] == widget.semesterCode) &&
          (q['wrongCount'] as int) > 0).toList();
      final resolved = questions.where((q) => q['status'] == '해제').length;
      return {'remainingWeakCount': questions.length - resolved,
        'resolutionRate': questions.isEmpty ? 0.0 : resolved * 100 / questions.length};
    } catch (_) {
      return {'error': true};
    }
  }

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
    statsFuture = _loadStats();
  }

  @override
  void didUpdateWidget(covariant WrongAnswerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshRevision != widget.refreshRevision) {
      wrongAnswersFuture = loadWrongAnswers();
      statsFuture = _loadStats();
    }
  }

  Future<void> _refresh() async {
    if (!sessionValid) return;
    setState(() { wrongAnswersFuture = loadWrongAnswers(); statsFuture = _loadStats(); });
    try { await Future.wait([wrongAnswersFuture, statsFuture]); } catch (_) { /* FutureBuilders show errors. */ }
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
      if ((streaks[group.key] ?? 0) >= 2) continue;
      final matching = snapshot.candidates.where((candidate) => snapshot.index.resolve(candidate).key == group.key).toList();
      final status = analysis.where((entry) => entry['identityKey'] == group.key).firstOrNull;
      final evaluated = snapshot.attempts.where((attempt) {
        if (snapshot.index.resolve(attempt).key != group.key) return false;
        return attempt['type'] == 'short_answer'
            ? SelfAssessment.parse(attempt['selfAssessment']) != null
            : attempt['isCorrect'] is bool;
      }).toList()..sort((a, b) => (b['createdAt']?.toString() ?? '').compareTo(a['createdAt']?.toString() ?? ''));
      final recent = evaluated.firstOrNull;
      final bool? latestCorrect = recent == null ? null : recent['type'] == 'short_answer'
          ? SelfAssessment.parse(recent['selfAssessment'])?.isFullyCorrect
          : recent['isCorrect'] as bool?;
      wrongAnswers.add({...?matching.firstOrNull, ...latest, if (status != null) ...{
        'weakStatus': status['status'], 'consecutiveCorrect': status['consecutiveCorrect']},
        'latestCorrect': latestCorrect});
    }
    return wrongAnswers;
  }




  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    final content = FutureBuilder<List<Map<String, dynamic>>>(
          future: wrongAnswersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const StudiaLoading();
            }

            if (snapshot.hasError) {
              return Center(child: StudiaError(message: '오답 기록을 불러오지 못했습니다.', onRetry: _refresh));
            }

            final wrongAnswers = snapshot.data ?? [];

            return RefreshIndicator(onRefresh: _refresh, child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: wrongAnswers.isEmpty ? 2 : wrongAnswers.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return FutureBuilder<Map<String, dynamic>>(
                    future: statsFuture,
                    builder: (context, stats) {
                      if (stats.hasError || stats.data?['error'] == true) return Center(child: StudiaError(message: '취약 문제 현황을 불러오지 못했습니다.', onRetry: _refresh));
                      if (!stats.hasData) return const StudiaLoading();
                      final data = stats.data;
                      Widget metric(String label, String value, Color color) => Expanded(child: Card(child: Padding(
                        padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: color)),
                          Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                        ]))));
                      return Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [
                        metric('남은 취약 문제', data == null ? '—' : '${data['remainingWeakCount']}', const Color(0xFFB91C1C)),
                        const SizedBox(width: 12),
                        metric('취약 문제 해소율', data == null ? '—' : '${(data['resolutionRate'] as num).toStringAsFixed(0)}%', const Color(0xFF15803D)),
                      ]));
                    },
                  );
                }
                if (wrongAnswers.isEmpty) return const StudiaEmpty(message: '저장된 오답이 없습니다.');
                final answer = wrongAnswers[index - 1];
                final isShortAnswer = answer['type'] == 'short_answer';
                final latestCorrect = answer['latestCorrect'] as bool?;
                final keyPoints = StudyStorage.normalizeKeyPoints(answer['keyPoints'], type: answer['type']);

                return Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: StudiaColors.border)),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isShortAnswer ? '주관식' : '객관식'}${answer['weakStatus'] == null ? '' : ' · ${answer['weakStatus']}'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(latestCorrect == null ? Icons.remove_circle_outline
                              : latestCorrect ? Icons.check_circle_outline : Icons.cancel_outlined,
                            size: 18, color: latestCorrect == null ? StudiaColors.textSecondary
                              : latestCorrect ? StudiaColors.success : StudiaColors.error),
                          const SizedBox(width: 6),
                          Text(latestCorrect == null ? '평가 기록 없음' : latestCorrect ? '정답' : '오답',
                            key: const ValueKey('wrong_answer_evaluation'),
                            style: TextStyle(fontWeight: FontWeight.bold,
                              color: latestCorrect == null ? StudiaColors.textSecondary
                                : latestCorrect ? StudiaColors.success : StudiaColors.error)),
                        ]),
                        if (answer['consecutiveCorrect'] != null)
                          Text('연속 정답 ${answer['consecutiveCorrect']} / 2회'),
                        const SizedBox(height: 8),
                        Text(
                          answer['question']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                        if ((answer['concept']?.toString() ?? '').isNotEmpty || (answer['subConcept']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('개념: ${[answer['concept'], answer['subConcept']].where((v) => v != null && v.toString().isNotEmpty).join(' · ')}',
                            style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          '학습 자료: ${answer['fileName']}',
                          style: const TextStyle(
                            fontSize: 13,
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
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            )),
                          ],
                        ),

                        const SizedBox(height: 16),

                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          shape: const Border(), collapsedShape: const Border(),
                          title: const Text('정답 및 해설', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF2563EB))),
                          children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          '내 답안: ${answer['userAnswer'] ?? ''}',
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 15, height: 1.65,
                          ),
                        ),
                        const SizedBox(height: 6),                       
                        Text(
                        '${isShortAnswer ? '모범 답안' : '정답'}: ${answer['correctAnswer'] ?? ''}',
                        style: const TextStyle(
                            color: Colors.green,
                            fontSize: 15, height: 1.65,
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
                            color: const Color(0xFFEAF2FF),
                            borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                const Text(
                                'AI 문제 해설',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2563EB),
                                ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                answer['explanation'].toString(),
                                style: const TextStyle(
                                    fontSize: 15, height: 1.65,
                                    color: Colors.black87,
                                ),
                                ),
                            ],
                            ),
                        ),
                        ],


                          ])],
                        ),
                        const SizedBox(height: 12),
                        // 주관식과 보기가 저장된 객관식을 다시 풀 수 있다.
                        if (isShortAnswer || (answer['options'] is List &&
                            (answer['options'] as List).isNotEmpty))
                        SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: const Color(0xFF0B1F3B)),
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
                                  statsFuture = _loadStats();
                                });
                                widget.onDataChanged?.call();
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
            ));
          },
        );
    if (widget.embedded) return content;
    return Scaffold(appBar: AppBar(title: const Text('오답 노트'), actions: [IconButton(onPressed: _refresh, tooltip: '오답 노트 새로고침', icon: const Icon(Icons.refresh))]), body: SafeArea(child: content));
  }
}
