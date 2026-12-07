import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../models/student.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/attendance_deck.dart';
import '../widgets/common.dart';

class SubjectAttendanceScreen extends StatefulWidget {
  const SubjectAttendanceScreen({super.key});

  @override
  State<SubjectAttendanceScreen> createState() => _SubjectAttendanceScreenState();
}

class _SubjectAttendanceScreenState extends State<SubjectAttendanceScreen> {
  final Store st = Store.instance;
  DateTime _date = D.today();
  String? _subject;
  int _period = 1;

  @override
  void initState() {
    super.initState();
    final subjects = _subjects;
    if (subjects.isNotEmpty) {
      _subject = subjects.first;
      _period = st.savedPeriod(_subject!);
    }
  }

  List<String> get _subjects {
    final codes = <String>{};
    for (final s in st.active) {
      codes.addAll(s.subjects);
    }
    final l = Subjects.order.where(codes.contains).toList();
    l.addAll(codes.where((x) => !Subjects.order.contains(x)));
    return l;
  }

  String _name(String c) => S.ur ? Subjects.ur(c) : Subjects.en(c);

  List<Student> get _students =>
      st.active.where((s) => _subject != null && s.subjects.contains(_subject)).toList();

  String get _dk => D.key(_date);

  Future<void> _menu(String v, List<Student> list) async {
    final sub = _subject;
    if (sub == null) return;
    if (v == 'all') {
      final saved = st.subjectAttendanceFor(_dk, sub, _period);
      for (final s in list) {
        if (!saved.containsKey(s.id)) st.setSubjectAtt(_dk, sub, _period, s.id, 'P');
      }
    } else if (v == 'clear') {
      final ok = await confirm(
        context,
        S.t('Clear this period?', 'یہ پیریڈ صاف کریں؟'),
        S.t('Attendance of this subject and period will be removed.', 'اس مضمون اور پیریڈ کی حاضری ختم ہو جائے گی۔'),
        ok: S.t('Clear', 'مٹائیں'),
      );
      if (ok) {
        for (final s in list) {
          st.clearSubjectAtt(_dk, sub, _period, s.id);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final subjects = _subjects;
        if (_subject != null && !subjects.contains(_subject)) {
          _subject = subjects.isEmpty ? null : subjects.first;
        }
        final sub = _subject;
        final students = _students;
        final saved = sub == null ? <String, String>{} : st.subjectAttendanceFor(_dk, sub, _period);
        var p = 0, a = 0, l = 0;
        for (final s in students) {
          final v = saved[s.id];
          if (v == null) continue;
          final c = v.split('|').first;
          if (c == 'P') {
            p++;
          } else if (c == 'A') {
            a++;
          } else if (c == 'L') {
            l++;
          }
        }
        return Scaffold(
          appBar: appBar(
            context,
            S.t('Attendance', 'حاضری'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => _menu(v, students),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'all', child: Text(S.t('Mark all present', 'سب کو حاضر کریں'))),
                  PopupMenuItem(value: 'clear', child: Text(S.t('Clear this period', 'یہ پیریڈ صاف کریں'))),
                ],
              ),
            ],
          ),
          body: subjects.isEmpty
              ? EmptyState(Icons.menu_book_outlined, S.t('No subjects assigned to students.', 'طلبہ کو کوئی مضمون الاٹ نہیں۔'))
              : Column(children: [
                  const AttModeSwitch(subject: true),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      children: [
                        for (final c in subjects)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: Center(
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(_name(c)),
                                selected: _subject == c,
                                onSelected: (_) => setState(() {
                                  _subject = c;
                                  _period = st.savedPeriod(c);
                                }),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                    child: Row(children: [
                      Expanded(child: AttDateBar(date: _date, onChanged: (d) => setState(() => _date = d))),
                      const SizedBox(width: 8),
                      PopupMenuButton<int>(
                        onSelected: (n) {
                          setState(() => _period = n);
                          if (sub != null) st.savePeriod(sub, n);
                        },
                        itemBuilder: (_) => [
                          for (var n = 1; n <= 10; n++)
                            PopupMenuItem<int>(value: n, child: Text('${S.t('Period', 'پیریڈ')} $n')),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                          decoration: BoxDecoration(color: AppColors.indigo, borderRadius: BorderRadius.circular(16)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.schedule_rounded, color: Colors.white, size: 17),
                            const SizedBox(width: 5),
                            Text('${S.t('Period', 'پیریڈ')} $_period',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                            const Icon(Icons.arrow_drop_down_rounded, color: Colors.white),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(11, 0, 11, 4),
                    child: AttStats(p: p, a: a, l: l, total: students.length),
                  ),
                  Expanded(
                    child: AttendanceDeck(
                      students: students,
                      highlightSubject: sub,
                      resetKey: '$_dk|$sub|$_period',
                      statusOf: (s) {
                        final v = saved[s.id];
                        return v == null ? null : Att.parse(v);
                      },
                      onMark: (s, c, r) {
                        if (sub != null) st.setSubjectAtt(_dk, sub, _period, s.id, r.isEmpty ? c : '$c|$r');
                      },
                      onClear: (s) {
                        if (sub != null) st.clearSubjectAtt(_dk, sub, _period, s.id);
                      },
                    ),
                  ),
                ]),
        );
      },
    );
  }
}
