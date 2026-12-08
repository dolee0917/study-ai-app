import 'package:flutter/material.dart';
import '../theme/studia_theme.dart';

class StudiaTabShell extends StatefulWidget {
  const StudiaTabShell({super.key, required this.pages});
  final List<WidgetBuilder> pages;

  @override
  State<StudiaTabShell> createState() => _StudiaTabShellState();
}

class _StudiaTabShellState extends State<StudiaTabShell> {
  int selected = 0;
  final visited = <int>{0};

  @override
  Widget build(BuildContext context) {
    const icons = [Icons.home_outlined, Icons.menu_book_outlined, Icons.science_outlined,
      Icons.bar_chart_outlined, Icons.person_outline];
    const labels = ['홈', '학습', '공학 실습', '분석', '내 정보'];
    return Scaffold(
      body: IndexedStack(index: selected, children: [
        for (var i = 0; i < labels.length; i++)
          visited.contains(i) ? Builder(builder: widget.pages[i]) : const SizedBox.shrink(),
      ]),
      bottomNavigationBar: ColoredBox(color: StudiaColors.primary,
        child: SafeArea(top: false, child: SizedBox(height: 64, child: Row(
          children: [for (var i = 0; i < labels.length; i++) Expanded(
            child: InkWell(onTap: () => setState(() { selected = i; visited.add(i); }),
              child: Semantics(button: true, selected: selected == i, label: labels[i],
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icons[i], size: 24, color: selected == i ? StudiaColors.selectedNav : Colors.white),
                  const SizedBox(height: 4),
                  Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: selected == i ? StudiaColors.selectedNav : Colors.white)),
                ]))))],
        )))),
    );
  }
}
