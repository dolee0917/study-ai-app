import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/subject_detail_screen.dart';

void main() {
  test('학기와 과목 및 사용자로 구분하고 동일 파일명의 노트는 보존한다', () {
    final notes = <Map<String, dynamic>>[
      {'id': '1', 'userId': 'a', 'semesterCode': '2026-1', 'subjectId': 'os', 'fileName': '강의.PDF'},
      {'id': '2', 'userId': 'a', 'semesterCode': '2026-1', 'subjectId': 'os', 'fileName': '강의.PDF'},
      {'id': '3', 'userId': 'b', 'semesterCode': '2026-1', 'subjectId': 'os', 'fileName': '강의.PDF'},
      {'id': '4', 'userId': 'a', 'semesterCode': '2026-2', 'subjectId': 'os', 'fileName': '강의.PDF'},
      {'id': '5', 'userId': 'a', 'semesterCode': '2026-1', 'subjectId': 'math', 'fileName': '강의.PDF'},
    ];
    final matches = subjectNotes(notes, 'a', '2026-1', 'os', ' pdf ');
    expect(matches.map((n) => n['id']), ['1', '2']);
    expect(subjectNotes(notes, 'a', '2026-1', 'os', '없음'), isEmpty);
    expect(subjectNotes(notes, 'a', '2025-1', 'os', ''), isEmpty);
  });
}
