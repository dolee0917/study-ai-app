import 'study_session.dart';

import 'package:flutter/material.dart';
import '../models/self_assessment.dart';
import '../services/study_storage.dart';
import '../theme/studia_theme.dart';

class QuizScreen extends StatefulWidget {
  final List<dynamic> questions;
  final String fileName;
  // 과목 및 학기 정보
  final String? subjectId;
  final String? semesterCode;
  final bool returnToHistory;

  const QuizScreen({
    super.key,
    required this.questions,
    required this.fileName,
    this.subjectId,
    this.semesterCode,
    this.returnToHistory = false,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class QuizResultSummary {
  QuizResultSummary(List<Map<String, dynamic>> answers)
      : multipleTotal = answers.where((a) => a['type'] == 'multiple_choice').length,
        multipleCorrect = answers.where((a) => a['type'] == 'multiple_choice' && a['isCorrect'] == true).length,
        shortTotal = answers.where((a) => a['type'] == 'short_answer').length,
        shortCorrect = answers.where((a) => a['type'] == 'short_answer' && a['selfAssessment'] == 'correct').length,
        shortIncorrect = answers.where((a) => a['type'] == 'short_answer' && SelfAssessment.parse(a['selfAssessment']) == SelfAssessment.incorrect).length;
  final int multipleTotal, multipleCorrect, shortTotal, shortCorrect, shortIncorrect;
  double get multipleAccuracy => multipleTotal == 0 ? 0 : multipleCorrect * 100 / multipleTotal;
  int get shortAssessed => shortCorrect + shortIncorrect;
  int get shortUnassessed => shortTotal - shortAssessed;
}

class _QuizScreenState extends State<QuizScreen> with StudySession<QuizScreen> {
  late final List<Map<String, dynamic>> _questions;
  late final String? _sessionUserId;
  int currentIndex = 0;
  int correctCount = 0;

  String? selectedAnswer;
  SelfAssessment? selectedSelfAssessment;
  final TextEditingController answerController =
      TextEditingController();
  final List<Map<String, dynamic>> answerHistory = [];
  Map<String, dynamic>? _currentAnswerRecord;
  bool _savingResult = false;

  bool isAnswered = false;
  bool isCorrect = false;

  bool get _currentQuestionComplete {
    if (!isAnswered || _questions.isEmpty) return false;
    final question = _questions[currentIndex];
    return question['type'] != 'short_answer' || selectedSelfAssessment != null;
  }

  @override
  void initState() {
    super.initState();
    _questions = widget.questions.map((question) => Map<String, dynamic>.from(question as Map)).toList();
    _sessionUserId = StudyStorage.currentUserId();
  }

  @override
  void dispose() {
    answerController.dispose();
    super.dispose();
  }

  void recordAnswer({
    required String question,
    required String userAnswer,
    required String correctAnswer,
    required bool? isCorrect,
    required String explanation,
    required dynamic options,
    required String type,
    required Map<String, dynamic> source,
  }) {
    final record = <String, dynamic>{
      'question': question,
      'userAnswer': userAnswer,
      'correctAnswer': correctAnswer,
      'isCorrect': isCorrect,
      'explanation': explanation,
      'options': options,
      'type': type,
      'keyPoints': StudyStorage.normalizeKeyPoints(source['keyPoints'], type: type),
      for (final key in ['questionId', 'noteId', 'concept', 'subConcept', 'difficulty'])
        if (source.containsKey(key)) key: source[key],
    };
    answerHistory.add(record);
    _currentAnswerRecord = record;
  }

  bool _confirmSelfAssessment() {
    final question = _questions[currentIndex];
    if (question['type'] != 'short_answer') return true;
    final assessment = selectedSelfAssessment;
    if (!isAnswered || assessment == null ||
        answerHistory.length != currentIndex + 1 ||
        !identical(answerHistory[currentIndex], _currentAnswerRecord) ||
        _currentAnswerRecord?['type'] != 'short_answer') {
      return false;
    }
    _currentAnswerRecord!['selfAssessment'] = assessment.storageValue;
    return true;
  }

  void _showRecordError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('답안 기록을 확인할 수 없습니다. 다시 시도해 주세요.')),
    );
  }
  
  void checkAnswer() {
    if (!sessionValid) return;
    // 이미 정답을 확인한 문제는 중복 기록하지 않음
    if (isAnswered) return;

    final question = _questions[currentIndex];

    final correctAnswer =
        question['answer'].toString().trim();

    final userAnswer =
        question['type'] == 'multiple_choice'
            ? (selectedAnswer ?? '')
            : answerController.text.trim();

    if (userAnswer.isEmpty) return;

    // 객관식만 자동 채점
    final bool? answerIsCorrect =
        question['type'] == 'multiple_choice'
            ? userAnswer == correctAnswer
            : null;

    setState(() {
      isAnswered = true;

      if (answerIsCorrect != null) {
        isCorrect = answerIsCorrect;

        if (answerIsCorrect) {
          correctCount++;
        }
      }
    });

    // 사용자 답안 및 정답 여부 기록
    recordAnswer(
      question: question['question'].toString(),
      userAnswer: userAnswer,
      correctAnswer: correctAnswer,
      isCorrect: answerIsCorrect,
      explanation: question['explanation']?.toString() ?? '',
      options: question['options'],
      type: question['type']?.toString() ?? 'short_answer',
      source: question,
    );
  }


  void nextQuestion() {
    if (!sessionValid || _savingResult || !_currentQuestionComplete) return;
    if (currentIndex < widget.questions.length - 1) {
      if (!_confirmSelfAssessment()) {
        _showRecordError();
        return;
      }
      setState(() {
        currentIndex++;
        selectedAnswer = null;
        selectedSelfAssessment = null;
        _currentAnswerRecord = null;
        answerController.clear();
        isAnswered = false;
        isCorrect = false;
      });
    } else {
      showResult();
    }
  }

  
  Future<void> saveQuizHistory(List<Map<String, dynamic>> answers) async {
    if (!sessionValid || _sessionUserId == null || StudyStorage.currentUserId() != _sessionUserId) {
      throw StateError('풀이 중 로그인 사용자가 변경되었습니다.');
    }
    await StudyStorage.saveQuizResult(
      fileName: widget.fileName,
      answers: answers,
      correctCount: correctCount,
      subjectId: widget.subjectId,
      semesterCode: widget.semesterCode,
      expectedUserId: _sessionUserId,
      expectedSession: sessionSnapshot,
    );
  }
  
  Future<void> showResult() async {
    if (!sessionValid || _savingResult || !_currentQuestionComplete ||
        currentIndex != widget.questions.length - 1) {
      return;
    }
    if (!_confirmSelfAssessment()) {
      _showRecordError();
      return;
    }
    final answers = answerHistory.map((answer) => <String, dynamic>{
      ...answer,
      if (answer['options'] is List) 'options': List<dynamic>.from(answer['options'] as List),
      if (answer['keyPoints'] is List) 'keyPoints': List<dynamic>.from(answer['keyPoints'] as List),
    }).toList();
    setState(() => _savingResult = true);
    // 복습 결과를 휴대폰 내부 저장소에 저장
    try {
      await saveQuizHistory(answers);
    } catch (e) {
      if (!mounted || !sessionValid) return;

      setState(() => _savingResult = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('복습 결과 저장에 실패했습니다: $e'),
        ),
      );
      return;
    }

    if (!mounted || !sessionValid) return;

    final summary = QuizResultSummary(answers);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AnimatedBuilder(
        animation: StudyStorage.authSession,
        builder: (context, child) {
          if (!sessionValid) {
            return AlertDialog(
              content: const Text('로그인 사용자가 변경되었습니다.'),
              actions: [TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('확인'),
              )],
            );
          }
          return AlertDialog(
        title: const Text('복습 완료!'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Card(color: const Color(0xFFEAF2FF), child: Padding(
              padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('객관식', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0B1F3B))),
                Text('정답 ${summary.multipleCorrect} / ${summary.multipleTotal}문제'),
                Text('정답률 ${summary.multipleAccuracy.toStringAsFixed(1)}%'),
              ]))),
            Card(color: Colors.white, child: Padding(
              padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('주관식 · 사용자 자기평가 기준', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0B1F3B))),
                Text('완전 정답 ${summary.shortCorrect} / ${summary.shortAssessed}문제'),
                Text('정답 ${summary.shortCorrect}개', style: const TextStyle(color: StudiaColors.success)),
                Text('오답 ${summary.shortIncorrect}개', style: const TextStyle(color: StudiaColors.error)),
                if (summary.shortUnassessed > 0) Text('평가 기록 없음 ${summary.shortUnassessed}개'),
              ]))),
          ])),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (mounted && sessionValid) Navigator.pop(this.context, widget.returnToHistory ? true : null);
            },
            child: Text(widget.returnToHistory ? '학습 기록 확인' : '학습 노트로 돌아가기'),
          ),
        ],
          );
        },
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    if (widget.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('복습 문제')),
        body: const Center(
          child: Text('생성된 문제가 없습니다.'),
        ),
      );
    }

    final question = _questions[currentIndex];

    final isMultipleChoice =
        question['type'] == 'multiple_choice';
    final keyPoints = StudyStorage.normalizeKeyPoints(
      question['keyPoints'], type: question['type']);

    final options =
        (question['options'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 복습 퀴즈'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${currentIndex + 1} / '
                '${widget.questions.length} 문제',
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.bold,
                ),
              ),
              LinearProgressIndicator(
                value: (currentIndex + 1) /
                    widget.questions.length,),

              const SizedBox(height: 12),

              LinearProgressIndicator(
                value: (currentIndex + (_currentQuestionComplete ? 1 : 0)) /
                    widget.questions.length,
                color: const Color(0xFF2563EB),
                backgroundColor: const Color(0xFFEAF2FF),
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),

              const SizedBox(height: 32),

              Text(
                isMultipleChoice ? '객관식 문제' : '주관식 문제',
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                question['question'].toString(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 28),

              if (isMultipleChoice)
                RadioGroup<String>(
                  groupValue: selectedAnswer,
                  onChanged: (value) {
                    if (isAnswered) return;

                    setState(() {
                      selectedAnswer = value;
                    });
                  },
                  child: Column(
                    children: options.map<Widget>((option) {
                      return Card(
                        color: selectedAnswer == option
                            ? const Color(0xFFEAF2FF)
                            : null,
                        child: RadioListTile<String>(
                          title: Text(option),
                          value: option,
                          enabled: !isAnswered,
                          activeColor: const Color(0xFF2563EB),
                        ),
                      );
                    }).toList(),
                  ),
                )

              else
                TextField(
                  controller: answerController,
                  enabled: !isAnswered,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: '정답을 입력해주세요.',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              if (isAnswered) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      if (isMultipleChoice)
                        Text(
                          isCorrect ? '정답입니다!' : '오답입니다.',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isCorrect
                                ? StudiaColors.success
                                : StudiaColors.error,
                          ),
                        )
                      else
                        const Text(
                          '모범답안 확인',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                      const SizedBox(height: 12),

                      Text(
                        '정답: ${question['answer']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      if (!isMultipleChoice && keyPoints.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text('핵심 정답 요소', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        for (final point in keyPoints) Text('• $point'),
                      ],
                      const SizedBox(height: 12),

                      Text(
                        '해설: ${question['explanation']}',
                        style: const TextStyle(height: 1.6),
                      ),
                    ],
                  ),
                ),

                if (question['type'] == 'short_answer') ...[
                  const SizedBox(height: 24),
                  const Text(
                    '나의 답안을 평가해 주세요.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(keyPoints.isEmpty
                      ? '모범 답안과 해설을 비교하여 선택하세요.'
                      : '모범 답안과 핵심 답안 요소를 비교하여 선택하세요.'),
                  const SizedBox(height: 12),
                  RadioGroup<SelfAssessment>(
                    groupValue: selectedSelfAssessment,
                    onChanged: (value) {
                      if (!sessionValid || _savingResult) return;
                      setState(() => selectedSelfAssessment = value);
                    },
                    child: Column(
                      children: [SelfAssessment.correct, SelfAssessment.incorrect].map((assessment) {
                        final selected = selectedSelfAssessment == assessment;
                        final description = switch (assessment) {
                          SelfAssessment.correct => '핵심 내용을 정확하게 설명했어요.',
                          SelfAssessment.partial => '핵심 내용을 틀렸거나 설명하지 못했어요.',
                          SelfAssessment.incorrect => '핵심 내용을 틀렸거나 설명하지 못했어요.',
                        };
                        final score = assessment.score;
                        return Card(
                          color: selected ? const Color(0xFFEAF2FF) : null,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: selected ? const Color(0xFF2563EB) : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: RadioListTile<SelfAssessment>(
                            value: assessment,
                            enabled: !_savingResult,
                            activeColor: const Color(0xFF2563EB),
                            title: Text('${assessment.displayName} · ${score % 1 == 0 ? score.toInt() : score}점'),
                            subtitle: Text(description),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (selectedSelfAssessment == null) ...[
                    const SizedBox(height: 12),
                    const Text('자기평가를 선택하면 다음 단계로 이동할 수 있습니다.'),
                  ],
                ],

                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _currentQuestionComplete && !_savingResult ? nextQuestion : null,
                  child: Text(
                    currentIndex ==
                            widget.questions.length - 1
                        ? '학습 결과 확인'
                        : '다음 문제',
                  ),
                ),
              ] else
                ElevatedButton(
                  onPressed: checkAnswer,
                  child: const Text('정답 확인'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
