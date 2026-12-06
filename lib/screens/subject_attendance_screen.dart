import 'package:flutter/material.dart';

import '../models/exam.dart';
import '../models/student.dart';
import '../services/store.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import '../theme/app_theme.dart';

class SubjectAttendanceScreen extends StatefulWidget {
  const SubjectAttendanceScreen({super.key});
  @override
  State<SubjectAttendanceScreen> createState() => _SubjectAttendanceScreenState();
}

class _SubjectAttendanceScreenState extends State<SubjectAttendanceScreen> {
  final Store st = Store.instance;
  late DateTime _date = D.today();
  String? _subject;
  int _period = 1;
  bool _editingPeriod = false;

  @override
  void initState() {
    super.initState();
    final subjects = _subjects;
    if (subjects.isNotEmpty) {
      _subject = subjects.first;
      _period = st.savedPeriod(_subject!);
      _editingPeriod = !(((st.settings['subjectPeriods'] as Map?) ?? const {}).containsKey(_subject));
    }
  }

  List<String> get _subjects {
    final codes = <String>{};
    for (final s in st.active) { codes.addAll(s.subjects); }
    return Subjects.order.where(codes.contains).toList()..addAll(codes.where((x) => !Subjects.order.contains(x)));
  }

  List<Student> get _students => st.active.where((s) => _subject != null && s.subjects.contains(_subject)).toList();

  Future<void> _setStatus(Student s, String status) async {
    String reason = '';
    if (status != 'P') {
      final picked = await pickReason(context, leave: status == 'L');
      if (picked == null) return;
      reason = picked;
    }
    st.setSubjectAtt(D.key(_date), _subject!, _period, s.id, status == 'P' ? 'P' : '$status|$reason');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final subjects = _subjects;
        if (_subject != null && !subjects.contains(_subject)) _subject = subjects.isEmpty ? null : subjects.first;
        final students = _students;
        final saved = _subject == null ? <String, String>{} : st.subjectAttendanceFor(D.key(_date), _subject!, _period);
        var p = 0, a = 0, l = 0;
        for (final v in saved.values) {
          final status = v.split('|').first;
          if (status == 'P') p++; else if (status == 'A') a++; else if (status == 'L') l++;
        }
        return Scaffold(
          appBar: appBar(context, 'Subject Attendance'),
          body: subjects.isEmpty
              ? const EmptyState(Icons.menu_book_outlined, 'No subjects are assigned to students. Add subject codes in student profiles first.')
              : ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 90), children: [
                  AppCard(padding: const EdgeInsets.all(12), child: Column(children: [
                    DropdownButtonFormField<String>(
                      value: _subject,
                      decoration: deco(context, 'Select Subject'),
                      items: subjects.map((x) => DropdownMenuItem(value: x, child: Text(Subjects.en(x)))).toList(),
                      onChanged: (v) => setState(() {
                        _subject = v;
                        if (v != null) _period = st.savedPeriod(v);
                        _editingPeriod = v == null || !(((st.settings['subjectPeriods'] as Map?) ?? const {}).containsKey(v));
                      }),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: DropdownButtonFormField<int>(
                        value: _period,
                        decoration: deco(context, 'Period Number'),
                        items: List.generate(12, (i) => i + 1).map((n) => DropdownMenuItem(value: n, child: Text('Period $n'))).toList(),
                        onChanged: _editingPeriod ? (v) {
                          if (v == null) return;
                          setState(() => _period = v);
                          st.savePeriod(_subject!, v);
                        } : null,
                      )),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: _editingPeriod ? 'Finish editing period' : 'Edit saved period',
                        onPressed: () => setState(() => _editingPeriod = !_editingPeriod),
                        icon: Icon(_editingPeriod ? Icons.check : Icons.edit),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      IconButton(onPressed: () => setState(() => _date = _date.subtract(const Duration(days: 1))), icon: const Icon(Icons.chevron_left)),
                      Expanded(child: TextButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: D.today());
                          if (d != null) setState(() => _date = d);
                        },
                        icon: const Icon(Icons.calendar_month), label: Text(D.full(_date)),
                      )),
                      IconButton(onPressed: D.key(_date) == D.key(D.today()) ? null : () => setState(() => _date = _date.add(const Duration(days: 1))), icon: const Icon(Icons.chevron_right)),
                    ]),
                    Row(children: [
                      _stat('Present', p, AppColors.present),
                      _stat('Absent', a, AppColors.absent),
                      _stat('Leave', l, AppColors.leave),
                      _stat('Pending', students.length - saved.length, Colors.blueGrey),
                    ]),
                  ])),
                  const SizedBox(height: 10),
                  if (students.isEmpty) const EmptyState(Icons.groups_outlined, 'No students are enrolled in this subject.')
                  else for (final student in students) _studentTile(student, saved[student.id] ?? ''),
                ]),
        );
      },
    );
  }

  Widget _stat(String label, int value, Color color) => Expanded(
    child: Container(margin: const EdgeInsets.symmetric(horizontal: 2), padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16)), Text(label, style: TextStyle(color: color, fontSize: 10))]),
    ),
  );

  Widget _studentTile(Student s, String value) {
    final code = value.split('|').first;
    Widget btn(String label, String status, Color color) => Expanded(child: Padding(
      padding: const EdgeInsets.only(left: 4),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 3),
          foregroundColor: code == status ? Colors.white : color,
          backgroundColor: code == status ? color : color.withOpacity(.08),
          side: BorderSide(color: color),
        ),
        onPressed: () => _setStatus(s, status),
        child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
      ),
    ));
    return AppCard(margin: const EdgeInsets.only(bottom: 7), padding: const EdgeInsets.all(9), child: Row(children: [
      Avatar(s, size: 42), const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        Text('Roll ${s.roll}', style: TextStyle(color: mutedText(context), fontSize: 11)),
        if (value.contains('|') && value.split('|').length > 1 && value.split('|')[1].isNotEmpty)
          Text(value.split('|')[1], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: statusColor(code), fontSize: 10)),
      ])),
      SizedBox(width: 150, child: Row(children: [
        btn('Present', 'P', AppColors.present),
        btn('Absent', 'A', AppColors.absent),
        btn('Leave', 'L', AppColors.leave),
      ])),
    ]));
  }
}
