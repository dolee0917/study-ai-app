import 'package:flutter/material.dart';

import '../services/study_storage.dart';
import '../models/engineering_practice.dart';
import 'engineering_practice_screen.dart';
import 'study_history_screen.dart';
import 'study_note_screen.dart';
import 'study_session.dart';
import 'wrong_answer_screen.dart';

List<Map<String, dynamic>> subjectNotes(Iterable<Map<String, dynamic>> notes,
    String uid, String semesterCode, String subjectId, String search) {
  final query = search.trim().toLowerCase();
  return notes.where((note) => note['userId'] == uid &&
      note['semesterCode'] == semesterCode && note['subjectId'] == subjectId &&
      (note['fileName']?.toString() ?? '').toLowerCase().contains(query)).toList();
}

class SubjectDetailScreen extends StatefulWidget {
  const SubjectDetailScreen({super.key, required this.year, required this.semester,
    required this.subjectId, required this.subjectName, required this.uploadBuilder});
  final int year;
  final String semester;
  final String subjectId;
  final String subjectName;
  final WidgetBuilder uploadBuilder;

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> with StudySession<SubjectDetailScreen> {
  late Future<List<Map<String, dynamic>>> _notes;
  int _tab = 0;
  String _search = '';
  String get _semesterCode => '${widget.year}-${widget.semester == '1학기' ? '1' : '2'}';

  @override
  void initState() {
    super.initState();
    _notes = StudyStorage.loadOwnedNotes();
  }

  void _refresh() {
    if (sessionValid) setState(() { _notes = StudyStorage.loadOwnedNotes(); });
  }

  Future<void> _open(WidgetBuilder builder) async {
    if (!sessionValid) return;
    await Navigator.push(context, MaterialPageRoute<void>(builder: builder));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    const blue = Color(0xFF2563EB);
    final practice = engineeringSubjects.where((subject) => subject.name == widget.subjectName).firstOrNull;
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(title: const Text('과목 상세', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          const Icon(Icons.folder_rounded, color: blue, size: 38),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.subjectName, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
            Text('${widget.year}학년도 ${widget.semester}', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          ])),
        ])),
        if (practice != null)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Material(
            color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(16),
            child: InkWell(borderRadius: BorderRadius.circular(16),
              onTap: () => _open((_) => EngineeringSubjectScreen(subject: practice)),
              child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
                Icon(practice.icon, color: blue),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${practice.name} 공학 실습', style: const TextStyle(
                    color: Color(0xFF0B1F3B), fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(practice.description, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                ])),
                const Icon(Icons.chevron_right, color: blue),
              ]))))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
          for (final (index, label) in ['학습 자료', '오답노트', '학습 기록'].indexed)
            Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: TextButton(
              style: TextButton.styleFrom(backgroundColor: _tab == index ? const Color(0xFF0B1F3B) : const Color(0xFFEFF1F4),
                foregroundColor: _tab == index ? Colors.white : const Color(0xFF111827),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => setState(() => _tab = index), child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)))),
        ])),
        Expanded(child: switch (_tab) {
          1 => WrongAnswerScreen(key: ValueKey('wrong-$_semesterCode-${widget.subjectId}'),
            subjectId: widget.subjectId, semesterCode: _semesterCode),
          2 => StudyHistoryScreen(key: ValueKey('history-$_semesterCode-${widget.subjectId}'),
            initialYear: widget.year, initialSemester: widget.semester, initialSubjectId: widget.subjectId),
          _ => _materials(),
        }),
      ])),
      bottomNavigationBar: _tab != 0 ? null : SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: SizedBox(height: 48,
          child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: blue, foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () => _open(widget.uploadBuilder), icon: const Icon(Icons.upload_file), label: const Text('PDF 업로드'))))),
    );
  }

  Widget _materials() => Column(children: [
    Padding(padding: const EdgeInsets.all(16), child: TextField(
      onChanged: (value) => setState(() => _search = value),
      decoration: const InputDecoration(labelText: '파일명 검색', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()))),
    Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(future: _notes, builder: (context, snapshot) {
      if (snapshot.hasError) { return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('학습 자료를 불러오지 못했습니다.'), TextButton(onPressed: _refresh, child: const Text('다시 시도'))])); }
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final all = subjectNotes(snapshot.data!, sessionUid!, _semesterCode, widget.subjectId, '');
      final filtered = subjectNotes(all, sessionUid!, _semesterCode, widget.subjectId, _search);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('학습 자료 ${all.length}개',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18))),
        const SizedBox(height: 12),
        Expanded(child: filtered.isEmpty ? Center(child: Text(all.isEmpty ? '저장된 학습 자료가 없습니다.' : '검색 결과가 없습니다.'))
          : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: filtered.length,
            itemBuilder: (context, index) {
              final note = filtered[index];
              final date = note['createdAt']?.toString() ?? '';
              return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: ListTile(contentPadding: const EdgeInsets.all(16),
                  leading: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFF2563EB)),
                  title: Text(note['fileName']?.toString() ?? '학습 자료', maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  subtitle: Text(date.length >= 10 ? date.substring(0, 10) : date, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open((_) => StudyNoteScreen(fileName: note['fileName'] as String,
                    summaryText: note['summaryText'] as String, originalText: note['originalText'] as String,
                    isFromHistory: true, noteId: note['id'] as String?, noteUserId: note['userId'] as String?,
                    semesterCode: note['semesterCode'] as String?, subjectId: note['subjectId'] as String?))));
            })),
      ]);
    })),
  ]);
}
