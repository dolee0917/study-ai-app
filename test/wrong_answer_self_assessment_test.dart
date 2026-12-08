import 'dart:convert';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/wrong_answer_retry_screen.dart';
import 'package:study_ai_app/screens/wrong_answer_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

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
  late StreamController<User?> events;
  setUp(() {
    uid = 'alice';
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => uid;
    events = installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Map<String, dynamic> short(String q, Object? assessment) => {
    'type': 'short_answer', 'question': q, 'userAnswer': '내 답',
    'correctAnswer': '모범 답', 'isCorrect': null, 'selfAssessment': assessment,
    'questionId': 'id-$q', 'noteId': 'note', 'concept': '개념',
    'subConcept': '세부', 'difficulty': 'hard', 'keyPoints': ['핵심'], 'explanation': '해설',
  };
  Map<String, dynamic> choice(String q, {bool correct = false, String answer = 'A'}) => {
    'type': 'multiple_choice', 'question': q, 'userAnswer': 'B',
    'correctAnswer': answer, 'isCorrect': correct, 'options': ['A', 'B'],
  };
  Future<void> save(List<Map<String, dynamic>> answers, {String subject = 'math', String semester = '2026-1'}) =>
      StudyStorage.saveQuizResult(fileName: 'book', answers: answers, correctCount: 0,
        subjectId: subject, semesterCode: semester);
  Future<void> open(WidgetTester tester, {String? subject = 'math', String? semester = '2026-1'}) async {
    await tester.pumpWidget(MaterialApp(home: WrongAnswerScreen(subjectId: subject, semesterCode: semester)));
    await tester.pumpAndSettle();
  }
  void expandView(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('주관식 평가와 객관식 오답을 구분하고 필터와 중복을 유지한다', (tester) async {
    expandView(tester);
    await save([short('부분', 'partial'), short('오답', 'incorrect'), short('정답', 'correct'),
      short('미평가', null), short('잘못됨', ['partial']), choice('객관식'), choice('객관식 정답', correct: true)]);
    await save([short('부분', 'partial')]);
    await save([short('다른 과목', 'incorrect')], subject: 'other');
    await save([short('다른 학기', 'incorrect')], semester: '2025-2');
    uid = 'bob';
    await save([short('다른 사용자', 'incorrect')]);
    uid = 'alice';
    await open(tester);
    expect(find.text('부분'), findsOneWidget);
    expect(find.text('오답'), findsNWidgets(4));
    expect(find.text('객관식'), findsOneWidget);
    for (final name in ['정답', '미평가', '잘못됨', '객관식 정답', '다른 과목', '다른 학기', '다른 사용자']) {
      expect(find.text(name), findsNothing);
    }
    expect(find.text('주관식 자기평가: 부분 정답'), findsNothing);
    expect(find.byKey(const ValueKey('wrong_answer_evaluation')), findsNWidgets(3));
  });

  testWidgets('같은 문구의 유형 및 다른 정답을 분리하고 객관식 해소가 주관식에 영향을 주지 않는다', (tester) async {
    expandView(tester);
    await save([short('같은 문제', 'partial'), choice('같은 문제')]);
    await save([choice('같은 문제', correct: true)]);
    await save([choice('같은 문제', correct: true)]);
    await save([short('다른 정답', 'partial'), {...short('다른 정답', 'incorrect'),
      'questionId': 'other-id', 'correctAnswer': '다른 답'}]);
    await open(tester);
    expect(find.text('같은 문제'), findsOneWidget);
    expect(find.text('주관식 자기평가: 부분 정답'), findsNothing);
    expect(find.byKey(const ValueKey('wrong_answer_evaluation')), findsNWidgets(3));
    expect(find.text('다른 정답'), findsNWidgets(2));
  });

  testWidgets('식별 가능한 재풀이 오답을 통합하고 모호한 재풀이는 원본을 보존한다', (tester) async {
    expandView(tester);
    await save([choice('재풀이'), choice('충돌', answer: 'A'), choice('충돌', answer: 'B')]);
    await StudyStorage.saveRetryResult(question: '재풀이', userAnswer: 'B', correctAnswer: 'A',
      isCorrect: false, subjectId: 'math', semesterCode: '2026-1', fileName: 'book', reviewType: 'recommended_review');
    final prefs = await SharedPreferences.getInstance();
    final rawRetries = jsonDecode(prefs.getString('quiz_retry_results')!) as List;
    rawRetries.insert(0, {'id': 'ambiguous', 'userId': 'alice', 'question': '충돌',
      'userAnswer': '모호한 답', 'isCorrect': false, 'subjectId': 'math', 'semesterCode': '2026-1', 'fileName': 'book'});
    final raw = jsonEncode(rawRetries);
    await prefs.setString('quiz_retry_results', raw);
    await open(tester);
    expect(find.text('재풀이'), findsOneWidget);
    expect(find.text('충돌'), findsNWidgets(2));
    expect(find.textContaining('모호한 답'), findsNothing);
    expect(prefs.getString('quiz_retry_results'), raw);
  });

  testWidgets('동일 내용의 다른 ID는 독립 표시하고 한 문제의 해소만 적용한다', (tester) async {
    expandView(tester);
    final a = {...choice('같은 객관식'), 'questionId': 'a', 'noteId': 'n'};
    final b = {...choice('같은 객관식'), 'questionId': 'b', 'noteId': 'n'};
    await save([a, b]);
    await open(tester);
    expect(find.text('같은 객관식'), findsNWidgets(2));
    await save([{...a, 'isCorrect': true}]);
    await save([{...a, 'isCorrect': true}]);
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.text('같은 객관식'), findsOneWidget);
    final dynamic state = tester.state(find.byType(WrongAnswerScreen));
    final remaining = await state.wrongAnswersFuture as List;
    expect(remaining.single['questionId'], 'b');
  });

  testWidgets('주관식 상세와 재풀이를 보이고 객관식 재풀이는 유지한다', (tester) async {
    await save([short('서술 문제', 'partial')]);
    await open(tester);
    expect(find.text('내 답안: 내 답'), findsNothing);
    await tester.ensureVisible(find.text('정답 및 해설'));
    await tester.tap(find.text('정답 및 해설'));
    await tester.pumpAndSettle();
    expect(find.text('내 답안: 내 답'), findsOneWidget);
    expect(find.text('모범 답안: 모범 답'), findsOneWidget);
    expect(find.text('• 핵심'), findsOneWidget);
    expect(find.text('해설'), findsOneWidget);
    expect(find.text('다시 풀기'), findsOneWidget);
    await save([choice('선택 문제')]);
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    await tester.ensureVisible(find.text('다시 풀기').first);
    await tester.tap(find.text('다시 풀기').first);
    await tester.pumpAndSettle();
    expect(find.byType(WrongAnswerRetryScreen), findsOneWidget);
  });

  for (final assessment in ['partial', 'incorrect']) {
    testWidgets('$assessment 주관식 문제에서 재풀이 화면으로 이동한다', (tester) async {
      await save([short('서술 문제', assessment)]);
      await open(tester);
      await tester.ensureVisible(find.text('다시 풀기'));
      await tester.tap(find.text('다시 풀기'));
      await tester.pumpAndSettle();
      expect(find.byType(WrongAnswerRetryScreen), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('모범 답안'), findsNothing);
    });
  }

  testWidgets('세션 변경 시 접근을 차단한다', (tester) async {
    await save([short('비공개', 'incorrect')]);
    await open(tester);
    uid = 'bob';
    events.add(_User('bob'));
    await tester.pump();
    expect(find.textContaining('로그인 사용자가 변경되었습니다.'), findsOneWidget);
    expect(find.text('비공개'), findsNothing);
  });

  testWidgets('임베디드 새로고침은 현재 과목의 새 오답과 개념을 반영한다', (tester) async {
    await save([short('이전 문제', 'incorrect')]);
    Widget screen(int revision) => MaterialApp(home: Scaffold(body: WrongAnswerScreen(
      embedded: true, subjectId: 'math', semesterCode: '2026-1', refreshRevision: revision)));
    await tester.pumpWidget(screen(0));
    await tester.pumpAndSettle();
    expect(find.text('개념: 개념 · 세부'), findsOneWidget);
    await save([short('새 문제', 'partial')]);
    await save([short('다른 과목 새 문제', 'incorrect')], subject: 'other');
    await tester.pumpWidget(screen(1));
    await tester.pumpAndSettle();
    expect(find.text('새 문제'), findsOneWidget);
    expect(find.text('다른 과목 새 문제'), findsNothing);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('작은 화면에서 긴 주관식 콘텐츠를 스크롤한다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final long = List.filled(80, '긴 내용').join(' ');
    await save([{...short('긴 문제', 'incorrect'), 'userAnswer': long,
      'correctAnswer': long, 'keyPoints': [long], 'explanation': long}]);
    await open(tester);
    await tester.ensureVisible(find.text('정답 및 해설'));
    await tester.tap(find.text('정답 및 해설'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('AI 문제 해설'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
