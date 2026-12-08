import 'study_session.dart';
import 'package:flutter/material.dart';
import '../models/self_assessment.dart';
import '../services/study_storage.dart';
import '../theme/studia_theme.dart';

class WrongAnswerRetryScreen extends StatefulWidget {
  final Map<String, dynamic> question;
  final int? currentNumber;
  final int? totalCount;
  final VoidCallback? onCompleted;
  final ValueChanged<bool>? onAnswerSaved;
  final bool isRecommendedReview;

  const WrongAnswerRetryScreen({
    super.key,
    required this.question,
    this.currentNumber,
    this.totalCount,
    this.onCompleted,
    this.onAnswerSaved,
    this.isRecommendedReview = false,
  });

  @override
  State<WrongAnswerRetryScreen> createState() =>
      _WrongAnswerRetryScreenState();
}

class _WrongAnswerRetryScreenState
    extends State<WrongAnswerRetryScreen> with StudySession<WrongAnswerRetryScreen> {
  late final String? _sessionUserId;
  String? selectedAnswer;
  bool isAnswered = false;
  bool isCorrect = false;
  bool isSaving = false;
  bool _shortSaved = false;
  final _shortAnswer = TextEditingController();
  SelfAssessment? _assessment;

  @override
  void initState() {
    super.initState();
    _sessionUserId = StudyStorage.currentUserId();
  }

  @override
  void dispose() {
    _shortAnswer.dispose();
    super.dispose();
  }

  Future<void> _saveShortAnswer() async {
    final assessment = _assessment;
    if (!sessionValid || !isAnswered || assessment == null || isSaving || _shortSaved) return;
    setState(() => isSaving = true);
    try {
      if (_sessionUserId == null || StudyStorage.currentUserId() != _sessionUserId) {
        throw StateError('풀이 중 로그인 사용자가 변경되었습니다.');
      }
      await StudyStorage.saveRetryResult(
        question: widget.question['question']?.toString() ?? '',
        userAnswer: _shortAnswer.text.trim(),
        correctAnswer: widget.question['correctAnswer']?.toString() ?? '',
        isCorrect: null,
        selfAssessment: assessment,
        reviewType: widget.isRecommendedReview ? 'recommended_review' : 'wrong_answer_retry',
        subjectId: widget.question['subjectId']?.toString(),
        semesterCode: widget.question['semesterCode']?.toString(),
        fileName: widget.question['fileName']?.toString(),
        questionMetadata: widget.question,
        expectedUserId: _sessionUserId,
        expectedSession: sessionSnapshot,
      );
      if (!mounted || !sessionValid) return;
      setState(() => _shortSaved = true);
      widget.onAnswerSaved?.call(assessment.isFullyCorrect);
      if (widget.onCompleted != null) {
        widget.onCompleted!();
      } else {
        Navigator.pop(context);
      }
    } catch (_) {
      if (!mounted || !sessionValid) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('재풀이 결과를 저장하지 못했습니다.')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Widget _buildShortAnswer() {
    final question = widget.question;
    final points = StudyStorage.normalizeKeyPoints(question['keyPoints'], type: 'short_answer');
    return PopScope(
      canPop: !isSaving,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.isRecommendedReview ? '추천 복습' : '오답 다시 풀기'), centerTitle: true),
        body: SafeArea(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('다시 도전해보세요!', style: TextStyle(fontSize: 22,
              fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
            const SizedBox(height: 24),
            Text(question['question']?.toString() ?? '', style: const TextStyle(fontSize: 18,
              fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            TextField(controller: _shortAnswer, enabled: !isAnswered && !isSaving,
              minLines: 3, maxLines: null,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: '답안 입력', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            if (!isAnswered)
              SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: _shortAnswer.text.trim().isEmpty ? null : () {
                  if (sessionValid) setState(() => isAnswered = true);
                }, child: const Text('답안 제출'))),
            if (isAnswered) ...[
              const Text('모범 답안', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(question['correctAnswer']?.toString() ?? ''),
              if (points.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('핵심 정답 요소', style: TextStyle(fontWeight: FontWeight.bold)),
                for (final point in points) Text('• $point'),
              ],
              if ((question['explanation']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('문제 해설', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(question['explanation'].toString()),
              ],
              const SizedBox(height: 24),
              const Text('나의 답안을 평가해 주세요.', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              RadioGroup<SelfAssessment>(groupValue: _assessment,
                onChanged: (value) {
                  if (!sessionValid || isSaving || _shortSaved) return;
                  setState(() => _assessment = value);
                },
                child: Column(children: [SelfAssessment.correct, SelfAssessment.incorrect].map((assessment) {
                  final score = assessment.score;
                  return RadioListTile<SelfAssessment>(
                    value: assessment, enabled: !isSaving && !_shortSaved,
                    activeColor: const Color(0xFF2563EB),
                    title: Text('${assessment.displayName} · ${score % 1 == 0 ? score.toInt() : score}점'),
                  );
                }).toList())),
              if (_assessment == null) const Text('자기평가를 선택하면 재풀이를 완료할 수 있습니다.'),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: _assessment == null || isSaving || _shortSaved ? null : _saveShortAnswer,
                child: Text(isSaving ? '저장 중...' : widget.isRecommendedReview
                  ? (widget.currentNumber == widget.totalCount ? '결과 확인' : '다음 문제') : '재풀이 완료'))),
            ],
          ]),
        )),
      ),
    );
  }

  
  Future<void> checkAnswer() async {
    if (selectedAnswer == null || isAnswered || isSaving) return;

    final correctAnswer =
        widget.question['correctAnswer'].toString().trim();

    final result = selectedAnswer!.trim() == correctAnswer;

    setState(() {
      isSaving = true;
    });

    try {
      if (!sessionValid || _sessionUserId == null || StudyStorage.currentUserId() != _sessionUserId) {
        throw StateError('풀이 중 로그인 사용자가 변경되었습니다.');
      }
      await StudyStorage.saveRetryResult(
        question: widget.question['question']?.toString() ?? '',
        userAnswer: selectedAnswer!,
        correctAnswer: correctAnswer,
        isCorrect: result,
        reviewType: widget.isRecommendedReview
            ? 'recommended_review'
            : 'wrong_answer_retry',
        subjectId: widget.question['subjectId']?.toString(),
        semesterCode: widget.question['semesterCode']?.toString(),
        fileName: widget.question['fileName']?.toString(),
        questionMetadata: widget.question,
        expectedUserId: _sessionUserId,
        expectedSession: sessionSnapshot,
      );
      if (!sessionValid) return;
      setState(() {
        isAnswered = true;
        isCorrect = result;
      });
      widget.onAnswerSaved?.call(result);
    } catch (e) {
      if (!mounted || !sessionValid) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('재풀이 결과를 저장하지 못했습니다.'),
        ),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    if (widget.question['type'] == 'short_answer') return _buildShortAnswer();
    final question = widget.question;

    final options =
        question['options'] as List<dynamic>? ?? [];
    final currentNumber = widget.currentNumber ?? 1;
    final totalCount = widget.totalCount ?? 1;

    return PopScope(
      canPop: !isSaving,
      child: Scaffold(
      appBar: AppBar(
        title: Text(widget.isRecommendedReview ? '오늘의 추천 복습' : '오답 다시 풀기'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isRecommendedReview
                    ? '오늘의 추천 문제를 풀어보세요!'
                    : '다시 도전해보세요!',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2563EB),
                ),
              ),

              const SizedBox(height: 24),

              Text('$currentNumber / $totalCount'),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: totalCount > 0
                    ? ((currentNumber - 1 + (isAnswered ? 1 : 0)) / totalCount)
                        .clamp(0.0, 1.0)
                    : 0.0,
                color: const Color(0xFF2563EB),
                backgroundColor: const Color(0xFFEAF2FF),
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 16),

              Text(
                question['question']?.toString() ?? '',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 20),

              // 객관식 보기 표시
              RadioGroup<String>(
                groupValue: selectedAnswer,
                onChanged: (value) {
                  if (isAnswered || isSaving) return;

                  setState(() {
                    selectedAnswer = value;
                  });
                },
                child: Column(
                  children: options.map<Widget>((option) {
                    final optionText = option.toString();

                    return RadioListTile<String>(
                      title: Text(optionText),
                      value: optionText,
                      enabled: !isAnswered && !isSaving,
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isAnswered || isSaving ? null : checkAnswer,
                  child: Text(isSaving ? '저장 중...' : '정답 확인하기'),
                ),
              ),

              if (isAnswered) ...[
                const SizedBox(height: 24),

                Text(
                  isCorrect
                      ? '정답입니다!'
                      : '아쉽지만 오답입니다.',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isCorrect
                        ? StudiaColors.success
                        : StudiaColors.error,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  '정답: ${question['correctAnswer']}',
                ),

                const SizedBox(height: 16),

                if ((question['explanation']
                            ?.toString() ?? '')
                        .isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2FF),
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AI 문제 해설',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          question['explanation']
                                  ?.toString() ??
                              '',
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      if (!sessionValid) return;
                      if (widget.onCompleted != null) {
                        widget.onCompleted!();
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    child: Text(widget.onCompleted == null
                        ? '오답 노트로 돌아가기'
                        : widget.currentNumber == widget.totalCount ? '복습 완료' : '다음 문제'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }
}
