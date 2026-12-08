import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/study_analysis_screen.dart';
import 'package:study_ai_app/screens/wrong_answer_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'study_test_support.dart';

void main() {
  final original = StudyStorage.currentUserId;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = original);

  testWidgets('선택한 학기를 전달하고 복귀 후 변경된 취약 통계를 새로고침한다', (tester) async {
    for (final semester in ['2026-1', '2025-2']) {
      await StudyStorage.saveQuizResult(fileName: 'book', subjectId: 'os', semesterCode: semester,
        correctCount: 0, answers: [{'question': '문제 $semester', 'type': 'multiple_choice',
          'correctAnswer': 'A', 'options': ['A', 'B'], 'isCorrect': false}]);
    }
    await tester.pumpWidget(MaterialApp(home: StudyAnalysisScreen(registeredSubjectsLoader: (_) async => [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('semester_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026학년도 1학기').last);
    await tester.pumpAndSettle();
    final button = find.widgetWithText(OutlinedButton, '취약 문제 복습하기');
    await tester.scrollUntilVisible(button, 250);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.widget<WrongAnswerScreen>(find.byType(WrongAnswerScreen)).semesterCode, '2026-1');
    expect(find.text('문제 2026-1'), findsOneWidget);
    expect(find.text('문제 2025-2'), findsNothing);
    for (var i = 0; i < 2; i++) {
      await StudyStorage.saveRetryResult(question: '문제 2026-1', userAnswer: 'A', correctAnswer: 'A',
        isCorrect: true, fileName: 'book', subjectId: 'os', semesterCode: '2026-1');
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(button, 250);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    expect(find.text('복습이 필요한 취약 문제가 없습니다.'), findsOneWidget);
  });
}
