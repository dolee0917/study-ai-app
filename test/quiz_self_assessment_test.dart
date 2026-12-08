import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/models/self_assessment.dart';
import 'package:study_ai_app/screens/quiz_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  final originalUser = StudyStorage.currentUserId;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  const shortAnswer = {
    'type': 'short_answer',
    'question': '설명하세요',
    'answer': '모범 답안 내용',
    'explanation': '해설 내용',
    'keyPoints': ['핵심 요소'],
  };
  const multipleChoice = {
    'type': 'multiple_choice',
    'question': '선택하세요',
    'options': ['A', 'B'],
    'answer': 'A',
    'explanation': '선택 해설',
  };

  Future<void> open(WidgetTester tester, List<Map<String, dynamic>> questions) async {
    await tester.pumpWidget(MaterialApp(
      home: QuizScreen(questions: questions, fileName: 'test.pdf'),
    ));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), '내 답안');
    await tapText(tester, '정답 확인');
  }

  SelfAssessment? selection(WidgetTester tester) => tester
      .widget<RadioGroup<SelfAssessment>>(find.byType(RadioGroup<SelfAssessment>))
      .groupValue;

  double? progress(WidgetTester tester) =>
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator).at(1)).value;

  ElevatedButton button(WidgetTester tester, String label) => tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, label));

  testWidgets('객관식 제출 전후에는 자기평가가 없다', (tester) async {
    await open(tester, [multipleChoice]);
    expect(find.text('나의 답안을 평가해 주세요.'), findsNothing);
    await tapText(tester, 'A');
    await tapText(tester, '정답 확인');
    expect(find.text('정답입니다!'), findsOneWidget);
    expect(find.text('나의 답안을 평가해 주세요.'), findsNothing);
  });

  testWidgets('주관식 제출 후에만 표시하고 각 평가를 변경할 수 있다', (tester) async {
    await open(tester, [shortAnswer]);
    expect(find.text('나의 답안을 평가해 주세요.'), findsNothing);
    await submit(tester);
    expect(find.text('나의 답안을 평가해 주세요.'), findsOneWidget);
    expect(find.text('모범 답안과 핵심 답안 요소를 비교하여 선택하세요.'), findsOneWidget);
    expect(find.text('정답: 모범 답안 내용'), findsOneWidget);
    expect(find.text('• 핵심 요소'), findsOneWidget);
    expect(find.text('해설: 해설 내용'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(selection(tester), isNull);
    expect(find.text('부분 정답 · 0.5점'), findsNothing);
    for (final assessment in [SelfAssessment.correct, SelfAssessment.incorrect]) {
      final tile = find.byWidgetPredicate((widget) =>
          widget is RadioListTile<SelfAssessment> && widget.value == assessment);
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(selection(tester), assessment);
    }
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('quiz_results'), isNull);
  });

  testWidgets('다음 문제에서 선택을 초기화하며 핵심 요소 없이도 평가한다', (tester) async {
    await open(tester, [shortAnswer, {...shortAnswer, 'keyPoints': <String>[]}]);
    await submit(tester);
    await tapText(tester, '오답 · 0점');
    expect(selection(tester), SelfAssessment.incorrect);
    await tapText(tester, '다음 문제');
    expect(find.text('나의 답안을 평가해 주세요.'), findsNothing);
    await submit(tester);
    expect(selection(tester), isNull);
    expect(find.text('모범 답안과 해설을 비교하여 선택하세요.'), findsOneWidget);
    expect(find.text('핵심 답안 요소'), findsNothing);
    expect(find.text('정답: 모범 답안 내용'), findsOneWidget);
    expect(find.text('해설: 해설 내용'), findsOneWidget);
  });

  testWidgets('제출과 평가를 완료해야 이동하고 진행률이 한 번 증가한다', (tester) async {
    await open(tester, [shortAnswer, multipleChoice]);
    expect(progress(tester), 0);
    expect(find.text('다음 문제'), findsNothing);
    final dynamic state = tester.state(find.byType(QuizScreen));
    state.nextQuestion();
    await tester.pump();
    expect(find.text('설명하세요'), findsOneWidget);
    await submit(tester);
    expect(progress(tester), 0);
    expect(button(tester, '다음 문제').onPressed, isNull);
    expect(find.text('자기평가를 선택하면 다음 단계로 이동할 수 있습니다.'), findsOneWidget);
    state.nextQuestion();
    await tester.pump();
    expect(find.text('설명하세요'), findsOneWidget);
    for (final label in ['오답 · 0점', '정답 · 1점']) {
      await tapText(tester, label);
      expect(progress(tester), 0.5);
      expect(button(tester, '다음 문제').onPressed, isNotNull);
    }
    await tapText(tester, '다음 문제');
    expect(progress(tester), 0.5);
    expect(find.text('선택하세요'), findsOneWidget);
    await tapText(tester, 'A');
    expect(progress(tester), 0.5);
    await tapText(tester, '정답 확인');
    expect(progress(tester), 1);
    expect(button(tester, '학습 결과 확인').onPressed, isNotNull);
  });

  testWidgets('마지막 주관식은 평가 전 결과 확인과 저장을 차단한다', (tester) async {
    await open(tester, [shortAnswer]);
    final dynamic state = tester.state(find.byType(QuizScreen));
    await submit(tester);
    expect(progress(tester), 0);
    expect(button(tester, '학습 결과 확인').onPressed, isNull);
    await state.showResult();
    await tester.pump();
    expect(find.text('복습 완료!'), findsNothing);
    expect((await SharedPreferences.getInstance()).getString('quiz_results'), isNull);
    await tapText(tester, '오답 · 0점');
    expect(progress(tester), 1);
    expect(button(tester, '학습 결과 확인').onPressed, isNotNull);
    await tapText(tester, '학습 결과 확인');
    expect(find.text('복습 완료!'), findsOneWidget);
    final answers = (await StudyStorage.loadQuizResults()).single['answers'] as List;
    expect(answers, hasLength(1));
    expect((answers.single as Map)['isCorrect'], isNull);
  });

  testWidgets('인증 세션이 바뀌면 자기평가 후 이동과 결과 저장을 차단한다', (tester) async {
    await open(tester, [shortAnswer]);
    final dynamic state = tester.state(find.byType(QuizScreen));
    await submit(tester);
    await tapText(tester, '오답 · 0점');
    StudyStorage.currentUserId = () => 'bob';
    state.nextQuestion();
    await state.showResult();
    await tester.pump();
    expect((await SharedPreferences.getInstance()).getString('quiz_results'), isNull);
    expect(find.text('복습 완료!'), findsNothing);
  });

  testWidgets('여러 주관식의 마지막 평가를 각 기존 기록에 연결한다', (tester) async {
    await open(tester, [
      {...shortAnswer, 'questionId': 'q1', 'noteId': 'n1', 'concept': '개념',
        'subConcept': '세부', 'difficulty': 'easy'},
      multipleChoice,
      {...shortAnswer, 'question': '두 번째 주관식', 'questionId': 'q2'},
    ]);
    final dynamic state = tester.state(find.byType(QuizScreen));
    await submit(tester);
    expect(state.answerHistory, hasLength(1));
    await tapText(tester, '정답 · 1점');
    await tapText(tester, '오답 · 0점');
    expect(state.answerHistory, hasLength(1));
    expect((state.answerHistory as List).single.containsKey('selfAssessment'), isFalse);
    await tapText(tester, '다음 문제');
    expect(state.answerHistory, hasLength(1));
    expect(state.answerHistory[0]['selfAssessment'], 'incorrect');
    await tapText(tester, 'A');
    await tapText(tester, '정답 확인');
    await tapText(tester, '다음 문제');
    await submit(tester);
    await tapText(tester, '정답 · 1점');
    await tapText(tester, '오답 · 0점');
    expect(state.answerHistory, hasLength(3));
    await tapText(tester, '학습 결과 확인');
    final result = (await StudyStorage.loadQuizResults()).single;
    final answers = result['answers'] as List;
    expect(answers, hasLength(3));
    expect(result['correctCount'], 1);
    expect(result['totalQuestions'], 3);
    expect(answers[0]['selfAssessment'], 'incorrect');
    expect(answers[0]['isCorrect'], isNull);
    expect(answers[0]['keyPoints'], ['핵심 요소']);
    for (final entry in {'questionId': 'q1', 'noteId': 'n1', 'concept': '개념',
      'subConcept': '세부', 'difficulty': 'easy'}.entries) {
      expect(answers[0][entry.key], entry.value);
    }
    expect(answers[1]['isCorrect'], isTrue);
    expect((answers[1] as Map).containsKey('selfAssessment'), isFalse);
    expect(answers[2]['questionId'], 'q2');
    expect(answers[2]['selfAssessment'], 'incorrect');
    expect(answers[2]['isCorrect'], isNull);
  });

  testWidgets('답안 기록 대응이 깨지면 이동과 결과 저장을 차단한다', (tester) async {
    await open(tester, [shortAnswer, shortAnswer]);
    final dynamic state = tester.state(find.byType(QuizScreen));
    await submit(tester);
    await tapText(tester, '정답 · 1점');
    (state.answerHistory as List).clear();
    await tapText(tester, '다음 문제');
    expect(find.text('1 / 2 문제'), findsOneWidget);
    expect(find.text('답안 기록을 확인할 수 없습니다. 다시 시도해 주세요.'), findsOneWidget);
  });
}
