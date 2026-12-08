import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';


class SubjectManagementScreen extends StatefulWidget {
  const SubjectManagementScreen({super.key, this.initialYear, this.initialSemester});
  final int? initialYear;
  final String? initialSemester;

  @override
  State<SubjectManagementScreen> createState() =>
      _SubjectManagementScreenState();
}

class _SubjectManagementScreenState
    extends State<SubjectManagementScreen> {
  int selectedYear = DateTime.now().year;
  String selectedSemester =
      DateTime.now().month <= 6 ? '1학기' : '2학기';

  @override
  void initState() {
    super.initState();
    selectedYear = widget.initialYear ?? selectedYear;
    selectedSemester = widget.initialSemester ?? selectedSemester;
  }


Future<void> deleteSubject(
  String subjectId,
  String subjectName,
) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) return;

  final semesterCode =
      '$selectedYear-${selectedSemester == '1학기' ? '1' : '2'}';

  final shouldDelete = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('수강 과목 삭제'),
        content: Text(
          '$subjectName 과목을 삭제하시겠습니까?\n'
          '삭제한 과목은 복구할 수 없습니다.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text(
              '삭제',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      );
    },
  );

  if (!mounted || shouldDelete != true) return;

  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('semesters')
        .doc(semesterCode)
        .collection('subjects')
        .doc(subjectId)
        .delete();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$subjectName 과목이 삭제되었습니다.'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('과목 삭제 실패: $e'),
      ),
    );
  }
}



Future<void> editSubject(
  String subjectId,
  String currentName,
) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final semesterCode =
      '$selectedYear-${selectedSemester == '1학기' ? '1' : '2'}';

  final subjectRef = FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('semesters')
      .doc(semesterCode)
      .collection('subjects')
      .doc(subjectId);

  final newName = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      String inputName = currentName;

      return AlertDialog(
        title: const Text('수강 과목 수정'),
        content: TextFormField(
          initialValue: currentName,
          maxLength: 50,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '과목명',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            inputName = value;
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = inputName.trim();

              if (name.isEmpty) {
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(
                  const SnackBar(
                    content: Text('과목명을 입력해주세요.'),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, name);
            },
            child: const Text('저장'),
          ),
        ],
      );
    },
  );

  
    if (!mounted || newName == null) return;

    final normalizedName = newName.trim().toLowerCase();
    final normalizedCurrentName = currentName.trim().toLowerCase();

    if (normalizedName == normalizedCurrentName) return;

    try {
    final existingSubjects = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('semesters')
        .doc(semesterCode)
        .collection('subjects')
        .get();

    final isDuplicate = existingSubjects.docs.any((doc) {
        if (doc.id == subjectId) return false;

        final existingName =
            (doc.data()['name'] as String? ?? '')
                .trim()
                .toLowerCase();

        return existingName == normalizedName;
    });

    if (isDuplicate) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('$newName 과목은 이미 등록되어 있습니다.'),
        ),
        );
        return;
    }

    await subjectRef.update({

      'name': newName,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('과목명이 $newName(으)로 수정되었습니다.'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('과목 수정 실패: $e')),
    );
  }
}



Future<bool> saveSubject(String subjectName) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('로그인 정보가 없습니다.'),
        ),
      );
    }
    return false;
  }

  final semesterCode =
      '$selectedYear-${selectedSemester == '1학기' ? '1' : '2'}';

  final subjectsRef = FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('semesters')
      .doc(semesterCode)
      .collection('subjects');

  try {
    // 현재 학기에 등록된 과목 확인
    final existingSubjects = await subjectsRef.get();

    final normalizedName = subjectName.trim().toLowerCase();

    // 동일한 이름의 과목이 있는지 검사
    final isDuplicate = existingSubjects.docs.any((doc) {
      final existingName =
          (doc.data()['name'] as String? ?? '')
              .trim()
              .toLowerCase();

      return existingName == normalizedName;
    });

    if (isDuplicate) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$subjectName 과목은 이미 등록되어 있습니다.',
            ),
          ),
        );
      }
      return false;
    }

    // 중복이 없는 경우에만 저장
    await subjectsRef.add({
      'name': subjectName.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return true;
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('과목 저장 실패: $e'),
        ),
      );
    }
    return false;
  }
}


Future<void> showAddSubjectDialog() async {
  final subjectName = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      String inputName = '';
      String? choice;

      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('수강 과목 추가'),
            content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                initialValue: choice,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '과목 선택'),
                items: const ['운영체제', '컴퓨터구조', '알고리즘', '네트워크', '자료구조', '시스템프로그래밍', '기타']
                    .map((name) => DropdownMenuItem(value: name, child: Text(name,
                      style: TextStyle(color: choice == name ? StudiaColors.accent : StudiaColors.textPrimary)))).toList(),
                onChanged: (value) => setDialogState(() => choice = value),
              ),
              if (choice == '기타') TextField(
                maxLength: 50,
                decoration: const InputDecoration(labelText: '과목명', border: OutlineInputBorder()),
                onChanged: (value) => inputName = value,
              ),
            ])),
            actions: [
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('취소'),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = choice == '기타' ? inputName.trim() : (choice ?? '');
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(dialogContext)
                        .showSnackBar(
                      const SnackBar(
                        content: Text('과목명을 입력해주세요.'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(
                    dialogContext,
                    name,
                  );
                },
                child: const Text('추가'),
              ),
            ],
          );
        },
      );
    },
  );
  
    if (!mounted || subjectName == null) return;

    final success = await saveSubject(subjectName);

    if (!mounted) return;

    if (success) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
        content: Text('$subjectName 과목이 저장되었습니다!'),
            ),
        );
    }

}



  @override
  Widget build(BuildContext context) {
    final years = List.generate(11, (index) => DateTime.now().year - 5 + index);
    final user = FirebaseAuth.instance.currentUser;
    final code = '$selectedYear-${selectedSemester == '1학기' ? '1' : '2'}';
    return Scaffold(
      appBar: AppBar(title: const Text('수강 과목 관리')),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Expanded(child: DropdownButtonFormField<int>(
            initialValue: selectedYear, isExpanded: true,
            decoration: const InputDecoration(labelText: '학년도'),
            items: years.map((year) => DropdownMenuItem(value: year, child: Text('$year년'))).toList(),
            onChanged: (value) { if (value != null) setState(() => selectedYear = value); },
          )),
          const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<String>(
            initialValue: selectedSemester, isExpanded: true,
            decoration: const InputDecoration(labelText: '학기'),
            items: ['1학기', '2학기'].map((term) => DropdownMenuItem(value: term, child: Text(term))).toList(),
            onChanged: (value) { if (value != null) setState(() => selectedSemester = value); },
          )),
        ])),
        Expanded(child: user == null ? const StudiaEmpty(message: '로그인 정보가 없습니다.') :
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('users').doc(user.uid).collection('semesters').doc(code)
                .collection('subjects').orderBy('createdAt').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: StudiaError(message: '과목 목록을 불러오지 못했습니다.', onRetry: () => setState(() {})));
              if (!snapshot.hasData) return const StudiaLoading();
              final subjects = snapshot.data!.docs;
              return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
                Text('등록 과목 ${subjects.length}개', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (subjects.isEmpty)
                  const StudiaEmpty(message: '등록된 과목이 없습니다.\n수강 과목을 추가해 주세요.'),
                for (final subject in subjects)
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: _subjectCard(
                    subject.id, subject.data()['name'] as String? ?? '이름 없음')),
              ]);
            },
          )),
      ])),
      bottomNavigationBar: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(onPressed: showAddSubjectDialog, style: StudiaButtonStyles.primary,
          icon: const Icon(Icons.add), label: const Text('과목 추가')),
      )),
    );
  }

  Widget _subjectCard(String id, String name) => StudiaCard(
    padding: const EdgeInsets.all(12),
    child: LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
      final icon = Container(width: 40, height: 40,
        decoration: BoxDecoration(color: StudiaColors.paleBlue, borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.menu_book_rounded, color: StudiaColors.accent, size: 24));
      final actions = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: '과목 수정', onPressed: () => editSubject(id, name),
          icon: const Icon(Icons.edit_outlined, size: 22, color: StudiaColors.textSecondary)),
        IconButton(tooltip: '과목 삭제', onPressed: () => deleteSubject(id, name),
          icon: const Icon(Icons.delete_outline, size: 22, color: StudiaColors.error)),
      ]);
      final title = Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600));
      return narrow
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [icon, const SizedBox(width: 12), Expanded(child: title)]),
              Align(alignment: Alignment.centerRight, child: actions),
            ])
          : Row(children: [icon, const SizedBox(width: 12), Expanded(child: title), actions]);
    }),
  );
}
