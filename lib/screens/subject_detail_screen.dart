import 'package:flutter/material.dart';

import '../services/study_storage.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';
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
      StudyStorage.noteDisplayName(note).toLowerCase().contains(query)).toList();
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
  int _revision = 0;
  String _search = '';
  bool _renaming = false;
  String get _semesterCode => '${widget.year}-${widget.semester == '1학기' ? '1' : '2'}';

  @override
  void initState() {
    super.initState();
    _notes = StudyStorage.loadOwnedNotes();
  }

  void _refresh() {
    if (sessionValid) setState(() { _notes = StudyStorage.loadOwnedNotes(); _revision++; });
  }

  Future<void> _open(WidgetBuilder builder) async {
    if (!sessionValid) return;
    await Navigator.push(context, MaterialPageRoute<void>(builder: builder));
    _refresh();
  }

  Future<void> _rename(Map<String, dynamic> note) async {
    final id = note['id'];
    if (_renaming || !sessionValid) return;
    if (id is! String || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('이 자료는 식별 정보가 없어 이름을 안전하게 변경할 수 없습니다.')));
      return;
    }
    final name = await showDialog<String>(context: context,
      builder: (_) => _RenameDialog(initialName: StudyStorage.noteDisplayName(note)));
    if (name == null || !sessionValid || !mounted) return;
    setState(() => _renaming = true);
    try {
      await StudyStorage.renameNote(noteId: id, semesterCode: _semesterCode,
          subjectId: widget.subjectId, displayName: name, expectedSession: sessionSnapshot);
      _refresh();
    } catch (_) {
      if (mounted && sessionValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('자료명을 변경하지 못했습니다. 다시 시도해주세요.')));
      }
    } finally {
      if (mounted) setState(() => _renaming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    const blue = Color(0xFF2563EB);
    final practice = engineeringSubjects.where((subject) => subject.name == widget.subjectName).firstOrNull;
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(actions: [IconButton(onPressed: _refresh, tooltip: '새로고침', icon: const Icon(Icons.refresh))], title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.subjectName, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text('${widget.year}학년도 ${widget.semester}', style: const TextStyle(fontSize: 13, color: Color(0xFFCBD5E1))),
      ])),
      body: SafeArea(child: Column(children: [
        const SizedBox(height: 16),
        if (practice != null)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Material(
            color: const Color(0xFFEAF2FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: StudiaColors.conceptBorder)),
            child: InkWell(borderRadius: BorderRadius.circular(16),
              onTap: () => _open((_) => EngineeringSubjectScreen(subject: practice)),
              child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
                Icon(practice.icon, color: blue, size: 24),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${practice.name} 공학 실습', style: const TextStyle(
                    color: Color(0xFF0B1F3B), fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(practice.description, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                ])),
                const Icon(Icons.chevron_right, color: blue, size: 20),
              ]))))),
        DefaultTabController(length: 3, child: TabBar(
          onTap: (value) => setState(() => _tab = value),
          labelColor: StudiaColors.accent, unselectedLabelColor: StudiaColors.textSecondary,
          indicatorColor: StudiaColors.accent, indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.tab,
          labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          tabs: const [Tab(text: '학습 자료'), Tab(text: '오답노트'), Tab(text: '학습 기록')],
        )),
        Expanded(child: IndexedStack(index: _tab, children: [
          _materials(),
          WrongAnswerScreen(key: ValueKey('wrong-$_semesterCode-${widget.subjectId}'),
            subjectId: widget.subjectId, semesterCode: _semesterCode, embedded: true, refreshRevision: _revision, onDataChanged: _refresh),
          StudyHistoryScreen(key: ValueKey('history-$_semesterCode-${widget.subjectId}'),
            initialYear: widget.year, initialSemester: widget.semester, initialSubjectId: widget.subjectId, embedded: true, refreshRevision: _revision, onDataChanged: _refresh),
        ])),
      ])),
      bottomNavigationBar: _tab != 0 ? null : SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: SizedBox(height: 52,
          child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () => _open(widget.uploadBuilder), icon: const Icon(Icons.add), label: const Text('학습 자료 추가'))))),
    );
  }

  Widget _materials() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _notes,
    builder: (context, snapshot) {
      final all = snapshot.hasData ? subjectNotes(snapshot.data!, sessionUid!, _semesterCode, widget.subjectId, '') : <Map<String, dynamic>>[];
      final filtered = subjectNotes(all, sessionUid!, _semesterCode, widget.subjectId, _search);
      return RefreshIndicator(
        onRefresh: () async { _refresh(); try { await _notes; } catch (_) {} },
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(16), children: [
          TextField(onChanged: (value) => setState(() => _search = value),
            decoration: const InputDecoration(labelText: '파일명 검색', prefixIcon: Icon(Icons.search))),
          const SizedBox(height: 16),
          if (snapshot.hasError)
            Center(child: StudiaError(message: '학습 자료를 불러오지 못했습니다.', onRetry: _refresh))
          else if (!snapshot.hasData)
            const StudiaLoading()
          else ...[
            Text('학습 자료 ${all.length}개', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              StudiaEmpty(message: all.isEmpty ? '저장된 학습 자료가 없습니다.' : '검색 결과가 없습니다.'),
            for (final note in filtered) _materialCard(note),
          ],
        ]),
      );
    },
  );

  Widget _materialCard(Map<String, dynamic> note) {
    final date = note['createdAt']?.toString() ?? '';
    return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: StudiaColors.border)),
      child: ListTile(contentPadding: const EdgeInsets.all(14),
        leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: StudiaColors.paleBlue, borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.description_outlined, color: StudiaColors.accent, size: 24)),
        title: Text(StudyStorage.noteDisplayName(note), maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        subtitle: Text(date.length >= 10 ? date.substring(0, 10) : date, style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
        trailing: IconButton(tooltip: '자료명 변경', onPressed: _renaming ? null : () => _rename(note),
          icon: const Icon(Icons.edit_outlined, size: 20, color: StudiaColors.textSecondary)),
        onTap: () => _open((_) => StudyNoteScreen(fileName: note['fileName'] as String,
          displayName: StudyStorage.noteDisplayName(note),
          summaryText: note['summaryText'] as String, originalText: note['originalText'] as String,
          isFromHistory: true, noteId: note['id'] as String?, noteUserId: note['userId'] as String?,
          semesterCode: note['semesterCode'] as String?, subjectId: note['subjectId'] as String?))));
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});
  final String initialName;
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController controller = TextEditingController(text: widget.initialName);
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('자료명 변경'),
    content: TextField(controller: controller, autofocus: true,
      decoration: const InputDecoration(labelText: '자료명')),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
      TextButton(onPressed: () {
        final value = controller.text.trim();
        if (value.isEmpty) return;
        Navigator.pop(context, value);
      }, child: const Text('변경'))],
  );
}
