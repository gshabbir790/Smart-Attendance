import 'package:flutter/material.dart';

import '../app_info.dart';
import '../l10n/strings.dart';
import '../models/student.dart';
import '../services/analytics.dart';
import '../services/messages.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'send_screen.dart';
import 'subject_attendance_screen.dart';
import 'settings_screen.dart';
import 'student_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int) onGo;
  const HomeScreen({super.key, required this.onGo});

  @override
  Widget build(BuildContext context) {
    final st = Store.instance;
    return Scaffold(
      body: ListenableBuilder(
        listenable: st,
        builder: (context, _) {
          final today = D.today();
          final key = D.key(today);
          final active = st.active;
          var p = 0, a = 0, l = 0;
          final absentToday = <Student>[];
          for (final s in active) {
            final x = st.getAtt(key, s.id);
            if (x == null) continue;
            if (x.s == 'P') {
              p++;
            } else if (x.s == 'A') {
              a++;
              absentToday.add(s);
            } else if (x.s == 'L') {
              l++;
            }
          }
          final marked = p + a + l;
          final pending = active.length - marked;

          // توجہ طلب طلبہ
          final streak = <MapEntry<Student, int>>[];
          if (st.dates.isNotEmpty) {
            for (final s in active) {
              final n = Analytics.streakAbsent(st, s);
              if (n >= 3) streak.add(MapEntry(s, n));
            }
            streak.sort((x, y) => y.value.compareTo(x.value));
          }

          // آخری 7 دن
          final last = st.dates.length > 7 ? st.dates.sublist(st.dates.length - 7) : st.dates;
          final lp = <double>[], la = <double>[], ll = <double>[];
          final labels = <String>[];
          for (final d in last) {
            var cp = 0, ca = 0, cl = 0;
            (st.att[d] ?? const <String, String>{}).forEach((id, v) {
              final c = v.split('|').first;
              if (c == 'P') {
                cp++;
              } else if (c == 'A') {
                ca++;
              } else if (c == 'L') {
                cl++;
              }
            });
            lp.add(cp.toDouble());
            la.add(ca.toDouble());
            ll.add(cl.toDouble());
            labels.add('${D.parse(d).day}');
          }

          return ListView(padding: EdgeInsets.zero, children: [
            _hero(context, today),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppCard(
                  child: Column(children: [
                    Row(children: [
                      DonutChart(
                        size: 118,
                        values: [p.toDouble(), a.toDouble(), l.toDouble()],
                        colors: const [AppColors.present, AppColors.absent, AppColors.leave],
                        centerText: '$marked/${active.length}',
                        subText: S.t('marked', 'لگ چکی'),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(S.t("Today's attendance", 'آج کی حاضری'),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 10),
                          _line(AppColors.present, S.t('Present', 'حاضر'), p),
                          _line(AppColors.absent, S.t('Absent', 'غیر حاضر'), a),
                          _line(AppColors.leave, S.t('Leave', 'رخصت'), l),
                          _line(Colors.grey, S.t('Pending', 'باقی'), pending),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => onGo(1),
                          icon: const Icon(Icons.fact_check_rounded),
                          label: Text(marked == 0 ? S.t('Take attendance', 'حاضری لگائیں') : S.t('Continue', 'جاری رکھیں')),
                        ),
                      ),
                      if (absentToday.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => SendScreen(
                                title: S.t('Notify absentees', 'غیر حاضر طلبہ کے والدین کو اطلاع'),
                                students: absentToday,
                                message: (s) => Messages.absentToday(s, key),
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: Text(S.t('Notify', 'اطلاع')),
                        ),
                      ],
                    ]),
                  ]),
                ),
                SectionTitle(S.t('Quick actions', 'فوری کام')),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.2,
                  children: [
                    _action(context, Icons.fact_check_rounded, S.t('Attendance', 'حاضری'), AppColors.present, () => onGo(1)),
                    _action(context, Icons.edit_note_rounded, S.t('New test', 'نیا ٹیسٹ'), AppColors.indigo, () => onGo(2)),
                    _action(context, Icons.insights_rounded, S.t('Reports', 'رپورٹس'), AppColors.teal, () => onGo(3)),
                    _action(context, Icons.groups_rounded, S.t('Students', 'طلبہ'), AppColors.leave, () => onGo(4)),
                    _action(context, Icons.menu_book_rounded, S.t('Subject attendance', 'سبجیکٹ وائز حاضری'), AppColors.absent,
                        () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SubjectAttendanceScreen()))),
                  ],
                ),
                if (last.isNotEmpty) ...[
                  SectionTitle(S.t('Last recorded days', 'آخری ریکارڈ شدہ دن')),
                  AppCard(
                    child: Column(children: [
                      StackedBarChart(
                        labels: labels,
                        series: [lp, la, ll],
                        colors: const [AppColors.present, AppColors.absent, AppColors.leave],
                        height: 160,
                      ),
                      const SizedBox(height: 8),
                      Wrap(spacing: 14, children: [
                        LegendDot(AppColors.present, S.t('Present', 'حاضر')),
                        LegendDot(AppColors.absent, S.t('Absent', 'غیر حاضر')),
                        LegendDot(AppColors.leave, S.t('Leave', 'رخصت')),
                      ]),
                    ]),
                  ),
                ],
                if (streak.isNotEmpty) ...[
                  SectionTitle(S.t('Needs attention (3+ days absent)', 'توجہ طلب (3+ دن غیر حاضر)')),
                  for (final e in streak.take(6))
                    AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(builder: (_) => StudentDetailScreen(student: e.key)),
                      ),
                      child: Row(children: [
                        Avatar(e.key, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(e.key.name, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                            Text('${S.t('Roll', 'رول')} ${e.key.roll}', style: TextStyle(fontSize: 12, color: mutedText(context))),
                          ]),
                        ),
                        Pill('${e.value} ${S.t('days in a row', 'دن مسلسل')}', AppColors.absent, icon: Icons.warning_amber_rounded),
                      ]),
                    ),
                ],
              ]),
            ),
          ]);
        },
      ),
    );
  }

  Widget _line(Color c, String label, int n) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Text('$n', style: const TextStyle(fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _action(BuildContext c, IconData icon, String label, Color color, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
      ]),
    );
  }

  Widget _hero(BuildContext context, DateTime today) {
    final st = Store.instance;
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 14, 12, 22),
      decoration: const BoxDecoration(
        gradient: AppColors.hero,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.school_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(st.school,
                  maxLines: 3,
                  softWrap: true,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.12, fontWeight: FontWeight.w800)),
              Text('${st.className}  •  ${st.sv('session')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
            ]),
          ),
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
          ),
        ]),
        const SizedBox(height: 18),
        Text(S.t('Welcome back', 'خوش آمدید'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 2),
        Text(D.full(today), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('$kAppName  v$kAppVersion', style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ]),
    );
  }
}
