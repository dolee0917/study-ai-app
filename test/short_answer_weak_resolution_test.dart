import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/wrong_answer_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalUser = StudyStorage.currentUserId;
  late String? uid;
  setUp(() {
    uid = 'alice';
    StudyStorage.currentUserId = () => uid;
    SharedPreferences.setMockInitialValues({});
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Map<String, dynamic> attempt(String id, Object? assessment, int time,
      {String owner = 'alice', String subject = 'math', String semester = '2026-1',
       String answer = '모범 답', bool retry = false}) => {
    'id': 'event-$time', 'userId': owner, 'questionId': id, 'noteId': 'note',
    'question': '문제 $id', 'type': 'short_answer', 'correctAnswer': answer,
    'userAnswer': '답변', 'isCorrect': null, 'selfAssessment': assessment,
    'subjectId': subject, 'semesterCode': semester, 'fileName': 'book',
    'createdAt': DateTime(2026, 1, 1, 0, 0, time).toIso8601String(),
    if (retry) 'reviewType': 'wrong_answer_retry',
  };

  Future<({String quizzes, String retries})> seed(List<Map<String, dynamic>> records) async {
    final quizzes = jsonEncode([for (final record in records.where((r) => r['reviewType'] == null))
      {...record, 'answers': [record]}]);
    final retries = jsonEncode(records.where((r) => r['reviewType'] != null).toList());
    SharedPreferences.setMockInitialValues({'quiz_results': quizzes, 'quiz_retry_results': retries});
    return (quizzes: quizzes, retries: retries);
  }

  test('오답과 모든 재풀이 경로, 미평가를 시간순으로 통합하고 기록을 보존한다', () async {
    final raw = await seed([
      attempt('q', 'partial', 1),
      attempt('q', 'correct', 2, retry: true),
      attempt('q', null, 3),
      {...attempt('q', 'correct', 4, retry: true), 'reviewType': 'history_retry'},
    ]);
    final item = (await StudyStorage.getQuestionAnalysis()).single;
    expect(item['wrongCount'], 1);
    expect(item['consecutiveCorrect'], 2);
    expect(item['status'], '해제');
    final stats = await StudyStorage.getWeakQuestionResolutionStats();
    expect([stats['totalWeakCount'], stats['resolvedCount'], stats['remainingWeakCount']], [1, 1, 0]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('quiz_results'), raw.quizzes);
    expect(prefs.getString('quiz_retry_results'), raw.retries);
    final saved = jsonDecode(raw.quizzes) as List;
    expect(saved.first['answers'].single['selfAssessment'], 'partial');
    expect((await StudyStorage.getMultipleChoiceStats())['totalCount'], 0);
  });

  for (final scenario in <(List<String?>, String, int)>[
    (['incorrect', 'correct'], '개선 중', 1),
    (['incorrect', 'correct', 'correct'], '해제', 2),
    (['incorrect', 'correct', 'incorrect'], '취약', 0),
    (['incorrect', 'correct', 'correct', 'incorrect'], '취약', 0),
    (['incorrect', 'correct', null, 'correct'], '해제', 2),
  ]) {
    test('평가 순서 ${scenario.$1}의 취약 상태와 연속 정답', () async {
      await seed([for (var i = 0; i < scenario.$1.length; i++)
        attempt('q', scenario.$1[i], i + 1, retry: i.isOdd)]);
      final item = (await StudyStorage.getQuestionAnalysis()).single;
      expect(item['status'], scenario.$2);
      expect(item['consecutiveCorrect'], scenario.$3);
    });
  }

  test('다른 사용자·학기·과목을 분리하고 ID 충돌 기록은 합치지 않는다', () async {
    await seed([
      attempt('q', 'incorrect', 1),
      attempt('q', 'correct', 2, subject: 'other'),
      attempt('q', 'correct', 3, semester: '2025-2'),
      attempt('q', 'correct', 4, owner: 'bob'),
      attempt('conflict', 'incorrect', 5, answer: '답 A'),
      attempt('conflict', 'correct', 6, answer: '답 B'),
    ]);
    final analysis = await StudyStorage.getQuestionAnalysis();
    expect(analysis, hasLength(3));
    expect(analysis.where((q) => q['questionId'] == 'conflict'), isEmpty);
    final math = await StudyStorage.getSubjectWeakQuestionStats(semesterCode: '2026-1', subjectId: 'math');
    expect(math['remainingWeakCount'], 1);
    final other = await StudyStorage.getSubjectWeakQuestionStats(semesterCode: '2026-1', subjectId: 'other');
    expect(other['remainingWeakCount'], 0);
    uid = 'bob';
    expect((await StudyStorage.getQuestionAnalysis()).single['wrongCount'], 0);
  });

  testWidgets('오답노트는 개선 중 연속 정답을 표시하고 해제 시 제외한다', (tester) async {
    await seed([attempt('q', 'partial', 1), attempt('q', 'correct', 2, retry: true)]);
    await tester.pumpWidget(const MaterialApp(home: WrongAnswerScreen(subjectId: 'math', semesterCode: '2026-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('주관식 · 개선 중'), findsOneWidget);
    expect(find.text('연속 정답 1 / 2회'), findsOneWidget);
    expect(find.text('정답'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    await seed([attempt('q', 'incorrect', 1), attempt('q', 'correct', 2, retry: true), attempt('q', 'correct', 3, retry: true)]);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WrongAnswerScreen(subjectId: 'math', semesterCode: '2026-1')));
    await tester.pumpAndSettle();
    expect(find.text('문제 q'), findsNothing);
    await seed([attempt('q', 'incorrect', 1), attempt('q', 'correct', 2, retry: true),
      attempt('q', 'correct', 3, retry: true), attempt('q', 'incorrect', 4, retry: true)]);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WrongAnswerScreen(subjectId: 'math', semesterCode: '2026-1')));
    await tester.pumpAndSettle();
    expect(find.text('문제 q'), findsOneWidget);
    expect(find.text('연속 정답 0 / 2회'), findsOneWidget);
  });
}
