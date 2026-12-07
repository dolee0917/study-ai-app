import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/study_home_screen.dart';

void main() {
  test('과목별 노트 수는 사용자와 학기별로 분리한다', () {
    final notes = <Map<String, dynamic>>[
      {'userId': 'a', 'semesterCode': '2026-1', 'subjectId': 'os'},
      {'userId': 'a', 'semesterCode': '2026-1', 'subjectId': 'os'},
      {'userId': 'a', 'semesterCode': '2026-1', 'subjectId': 'math'},
      {'userId': 'a', 'semesterCode': '2026-2', 'subjectId': 'os'},
      {'userId': 'b', 'semesterCode': '2026-1', 'subjectId': 'os'},
      {'userId': 'a', 'semesterCode': '2026-1'},
    ];
    expect(countSubjectNotes(notes, 'a', '2026-1'), {'os': 2, 'math': 1});
    expect(countSubjectNotes(notes, 'a', '2026-2'), {'os': 1});
    expect(countSubjectNotes(notes, 'b', '2026-1'), {'os': 1});
    expect(countSubjectNotes(notes, 'a', '2025-1'), isEmpty);
  });
}
