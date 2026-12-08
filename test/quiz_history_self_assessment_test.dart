import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/models/self_assessment.dart';
import 'package:study_ai_app/screens/quiz_history_detail_screen.dart';
import 'package:study_ai_app/screens/quiz_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'package:study_ai_app/theme/studia_theme.dart';

import 'study_test_support.dart';

class _User implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final originalUser = StudyStorage.currentUserId;
  late String? uid;
  late dynamic events;
  setUp(() {
    uid = 'alice';
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => uid;
    events = installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Map<String, dynamic> answer([Object? assessment]) => {
    'type': 'short_answer', 'question': '서술 문제', 'userAnswer': '내 답안',
    'correctAnswer': '모범답안', 'explanation': '상세 해설',
    'keyPoints': ['핵심 개념'], 'isCorrect': null,
    'questionId': 'q1', 'noteId': 'n1', 'concept': '개념',
    'subConcept': '세부', 'difficulty': 'hard',
    'selfAssessment': ?assessment,
  };

  Future<void> open(WidgetTester tester, List<Map<String, dynamic>> answers,
      {String owner = 'alice'}) async {
    await tester.pumpWidget(MaterialApp(home: QuizHistoryDetailScreen(result: {
      'userId': owner, 'fileName': '기록', 'answers': answers,
      'subjectId': 'math', 'semesterCode': '2026-1',
    })));
    await tester.pumpAndSettle();
  }

  testWidgets('주관식 평가 상태와 기존 답안 및 해설을 표시한다', (tester) async {
    for (final entry in <(Object?, String, Color)>[
      ('correct', '정답', StudiaColors.success), ('partial', '부분 정답', StudiaColors.warning),
      ('incorrect', '오답', StudiaColors.error), (null, '평가 기록 없음', StudiaColors.textSecondary),
      ('unknown', '평가 기록 없음', StudiaColors.textSecondary), (42, '평가 기록 없음', StudiaColors.textSecondary),
      (true, '평가 기록 없음', StudiaColors.textSecondary), (['correct'], '평가 기록 없음', StudiaColors.textSecondary),
      ({'value': 'correct'}, '평가 기록 없음', StudiaColors.textSecondary),
    ]) {
      await open(tester, [answer(entry.$1)]);
      final label = find.text('주관식 자기평가: ${entry.$2}');
      expect(label, findsOneWidget);
      expect(tester.widget<Text>(label).style!.color, entry.$3);
      expect(find.text('내가 제출한 답: 내 답안'), findsOneWidget);
      expect(find.text('정답: 모범답안'), findsOneWidget);
      expect(find.text('• 핵심 개념'), findsOneWidget);
      expect(find.text('상세 해설'), findsOneWidget);
    }
    await open(tester, [{...answer(), 'selfAssessment': null}]);
    expect(find.text('주관식 자기평가: 평가 기록 없음'), findsOneWidget);
  });

  testWidgets('객관식은 잘못 포함된 자기평가보다 자동 채점 결과를 사용한다', (tester) async {
    for (final correct in [true, false]) {
      await open(tester, [{...answer('partial'), 'type': 'multiple_choice',
        'options': ['A', 'B'], 'isCorrect': correct}]);
      expect(find.text(correct ? '객관식 자동 채점: 정답입니다.' : '객관식 자동 채점: 오답입니다.'), findsOneWidget);
      expect(find.textContaining('주관식 자기평가:'), findsNothing);
    }
  });

  testWidgets('다시 풀기는 평가를 초기화하고 메타데이터와 기존 기록을 보존한다', (tester) async {
    final original = answer('partial');
    await open(tester, [original]);
    await tester.tap(find.text('전체 문제 다시 풀기'));
    await tester.pumpAndSettle();
    final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
    final question = quiz.questions.single as Map;
    expect(question.containsKey('selfAssessment'), isFalse);
    for (final key in ['questionId', 'noteId', 'concept', 'subConcept', 'difficulty', 'keyPoints']) {
      expect(question[key], original[key]);
    }
    expect(quiz.subjectId, 'math');
    expect(quiz.semesterCode, '2026-1');
    final dynamic state = tester.state(find.byType(QuizScreen));
    expect(state.selectedSelfAssessment, isNull);
    await tester.enterText(find.byType(TextField), '새 답안');
    await tester.tap(find.text('정답 확인'));
    await tester.pumpAndSettle();
    expect(tester.widget<RadioGroup<SelfAssessment>>(find.byType(RadioGroup<SelfAssessment>)).groupValue, isNull);
    expect(original['selfAssessment'], 'partial');
    expect((await SharedPreferences.getInstance()).getString('quiz_results'), isNull);
  });

  testWidgets('다른 사용자와 변경된 세션은 상세 기록에 접근하지 못한다', (tester) async {
    await open(tester, [answer('correct')], owner: 'bob');
    expect(find.textContaining('로그인 사용자가 변경되었습니다.'), findsOneWidget);
    await open(tester, [answer('correct')]);
    expect(find.text('전체 문제 다시 풀기'), findsOneWidget);
    uid = 'bob';
    events.add(_User('bob'));
    await tester.pump();
    expect(find.textContaining('로그인 사용자가 변경되었습니다.'), findsOneWidget);
    expect(find.text('전체 문제 다시 풀기'), findsNothing);
  });

  testWidgets('작은 화면에서 긴 답안과 해설을 스크롤한다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final longText = List.filled(100, '긴 내용').join(' ');
    await open(tester, [{...answer('partial'), 'userAnswer': longText,
      'correctAnswer': longText, 'explanation': longText, 'keyPoints': [longText]}]);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('문제 해설'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('긴 파일명도 확대 글자에서 함께 스크롤하고 재풀이 버튼을 유지한다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final longName = List.filled(100, '긴 파일 이름').join(' ');
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: QuizHistoryDetailScreen(result: {'userId': 'alice', 'fileName': longName, 'answers': [answer('partial')]}),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('서술 문제'), 300);
    expect(find.text('서술 문제'), findsOneWidget);
    expect(find.text('전체 문제 다시 풀기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
