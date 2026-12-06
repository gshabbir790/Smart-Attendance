import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/student.dart';
import '../services/analytics.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final Store st = Store.instance;
  String _q = '';
  String _group = 'ALL';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final q = _q.trim().toLowerCase();
        final all = st.active;
        final groups = <String>{for (final s in all) s.group.toUpperCase()}.toList()..sort();
        final list = all.where((s) {
          if (_group != 'ALL' && s.group.toUpperCase() != _group) return false;
          if (q.isEmpty) return true;
          return s.name.toLowerCase().contains(q) ||
              s.father.toLowerCase().contains(q) ||
              '${s.roll}' == q ||
              s.enroll.contains(q) ||
              s.phone.contains(q);
        }).toList();
        return Scaffold(
          appBar: appBar(context, 'Students (${all.length})', back: false, actions: [
            IconButton(tooltip: 'Import Excel', icon: const Icon(Icons.upload_file_rounded),
              onPressed: () async { final n = await importStudentsFromExcel(context); if (mounted && n > 0) toast(context, '$n students imported'); }),
          ]),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: deco(context, S.t('Search name, roll, enrollment, phone', 'نام، رول، انرولمنٹ یا نمبر تلاش کریں'), icon: Icons.search_rounded),
              ),
            ),
            if (groups.length > 1)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final g in ['ALL', ...groups])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6, top: 4),
                        child: ChoiceChip(
                          label: Text(g == 'ALL' ? S.t('All', 'سب') : _gName(g)),
                          selected: _group == g,
                          onSelected: (_) => setState(() => _group = g),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(Icons.search_off_rounded, S.t('No student found', 'کوئی طالب علم نہیں ملا'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                      itemCount: list.length,
                      itemBuilder: (context, i) => _tile(context, list[i]),
                    ),
            ),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const StudentFormScreen())),
            icon: const Icon(Icons.person_add_alt_1), label: const Text('Add Student'),
          ),
        );
      },
    );
  }

  String _gName(String g) {
    switch (g) {
      case 'HUMANITIES':
        return S.t('Humanities', 'ہیومینٹیز');
      case 'GENERAL SCIENCE':
        return S.t('Gen. Science', 'جنرل سائنس');
      case 'PRE ENGINEERING':
        return S.t('Pre-Eng', 'پری انجینئرنگ');
      default:
        return g;
    }
  }

  Widget _tile(BuildContext context, Student s) {
    final ov = Analytics.overall(st, s);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentDetailScreen(student: s))),
      child: Row(children: [
        Avatar(s, size: 54),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14), overflow: TextOverflow.ellipsis),
            Text('${S.t('S/O', 'ولد')} ${s.father}', style: TextStyle(fontSize: 12, color: mutedText(context)), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text('${S.t('Roll', 'رول')} ${s.roll}  •  ${s.enroll}  •  ${s.groupShort}',
                style: TextStyle(fontSize: 11.5, color: mutedText(context))),
          ]),
        ),
        if (ov.total > 0)
          Pill('${ov.pct.toStringAsFixed(0)}%', pctColor(ov.pct, warn: st.iv('alertPct').toDouble())),
        PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') {
              await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentFormScreen(student: s)));
            } else if (v == 'delete') {
              final ok = await confirm(context, 'Delete student?', 'Delete ${s.name} and remove this student from attendance and test records?', ok: 'Delete');
              if (ok) st.deleteStudent(s.id);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ]),
    );
  }
}
