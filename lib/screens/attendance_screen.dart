import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/student.dart';
import '../services/messages.dart';
import '../services/store.dart';
import '../utils/dates.dart';
import '../widgets/attendance_deck.dart';
import '../widgets/common.dart';
import 'send_screen.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final Store st = Store.instance;
  DateTime _date = D.today();

  String get _key => D.key(_date);

  Future<void> _menu(String v, List<Student> absent) async {
    if (v == 'all') {
      final ok = await confirm(
        context,
        S.t('Mark all present?', 'سب کو حاضر کریں؟'),
        S.t('Only students not yet marked will be set to Present.', 'صرف وہ طلبہ حاضر ہوں گے جن کی حاضری ابھی نہیں لگی۔'),
        ok: S.t('Yes', 'جی ہاں'),
      );
      if (ok) st.markAllPresent(_key);
    } else if (v == 'clear') {
      final ok = await confirm(
        context,
        S.t('Clear this day?', 'اس دن کی حاضری مٹائیں؟'),
        S.t('All attendance of this date will be removed.', 'اس تاریخ کی تمام حاضری ختم ہو جائے گی۔'),
        ok: S.t('Clear', 'مٹائیں'),
      );
      if (ok) st.clearDay(_key);
    } else if (v == 'notify') {
      if (absent.isEmpty) {
        toast(context, S.t('No absent students on this day', 'اس دن کوئی غیر حاضر نہیں'));
        return;
      }
      if (!mounted) return;
      final key = _key;
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SendScreen(
            title: S.t('Notify absentees', 'غیر حاضر طلبہ کے والدین کو اطلاع'),
            students: absent,
            message: (s) => Messages.absentToday(s, key),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final list = st.active;
        var p = 0, a = 0, l = 0;
        final absent = <Student>[];
        for (final s in list) {
          final x = st.getAtt(_key, s.id);
          if (x == null) continue;
          if (x.s == 'P') {
            p++;
          } else if (x.s == 'A') {
            a++;
            absent.add(s);
          } else {
            l++;
          }
        }
        return Scaffold(
          appBar: appBar(
            context,
            S.t('Attendance', 'حاضری'),
            back: false,
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => _menu(v, absent),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'all', child: Text(S.t('Mark all present', 'سب کو حاضر کریں'))),
                  PopupMenuItem(value: 'notify', child: Text(S.t('Notify absentees', 'غیر حاضر کے والدین کو اطلاع'))),
                  PopupMenuItem(value: 'clear', child: Text(S.t('Clear this day', 'اس دن کی حاضری مٹائیں'))),
                ],
              ),
            ],
          ),
          body: Column(children: [
            const AttModeSwitch(subject: false),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: AttDateBar(date: _date, onChanged: (d) => setState(() => _date = d)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 0, 11, 4),
              child: AttStats(p: p, a: a, l: l, total: list.length),
            ),
            Expanded(
              child: AttendanceDeck(
                students: list,
                resetKey: _key,
                statusOf: (s) => st.getAtt(_key, s.id),
                onMark: (s, c, r) => st.setAtt(_key, s.id, c, r),
                onClear: (s) => st.clearAtt(_key, s.id),
              ),
            ),
          ]),
        );
      },
    );
  }
}
