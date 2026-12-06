import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../models/student.dart';
import '../services/analytics.dart';
import '../services/messages.dart';
import '../services/messenger.dart';
import '../services/pdf_reports.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/pdf_actions.dart';
import 'send_screen.dart';

class StudentDetailScreen extends StatelessWidget {
  final Student student;
  const StudentDetailScreen({super.key, required this.student});

  Widget _row(BuildContext c, String k, String v) {
    if (v.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 118, child: Text(k, style: TextStyle(fontSize: 12.5, color: mutedText(c)))),
        Expanded(child: SelectableText(v, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
      ]),
    );
  }

  Widget _act(IconData icon, String label, Color color, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Icon(icon, color: color),
              const SizedBox(height: 3),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = Store.instance;
    final s = student;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final ov = Analytics.overall(st, s);
        final okPhone = Messenger.valid(s.phone);

        // مہینہ وار
        final keys = <String>{for (final d in st.dates) d.substring(0, 7)}.toList()..sort();
        final monthStats = <MapEntry<String, StudentStat>>[];
        final monthDays = <String, int>{};
        for (final k in keys) {
          final y = int.parse(k.substring(0, 4));
          final m = int.parse(k.substring(5, 7));
          final ms = Analytics.month(st, y, m);
          for (final x in ms.stats) {
            if (x.s.id == s.id) {
              monthStats.add(MapEntry(k, x));
              monthDays[k] = ms.days.length;
            }
          }
        }

        final myTests = st.tests.where((t) => t.subject == 'ALL' || s.subjects.contains(t.subject)).toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        final now = DateTime.now();
        return Scaffold(
          appBar: appBar(context, S.t('Student profile', 'طالب علم پروفائل')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 28), children: [
            AppCard(
              radius: 26,
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                GestureDetector(onTap: () => showPhoto(context, s), child: Avatar(s, size: 130, circle: false)),
                const SizedBox(height: 12),
                Text(s.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                Text('${S.t('S/O', 'ولد')} ${s.father}', style: TextStyle(color: mutedText(context), fontSize: 14)),
                const SizedBox(height: 10),
                Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
                  Pill('${S.t('Roll', 'رول')} ${s.roll}', AppColors.indigo),
                  Pill(s.groupShort, AppColors.leave),
                  if (ov.total > 0) Pill('${S.t('Attendance', 'حاضری')} ${ov.pct.toStringAsFixed(0)}%', pctColor(ov.pct)),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  _act(Icons.call_rounded, S.t('Call', 'کال'), AppColors.indigo, okPhone ? () => Messenger.call(s.phone) : null),
                  const SizedBox(width: 8),
                  _act(Icons.chat_rounded, 'WhatsApp', const Color(0xFF25D366), okPhone ? () => Messenger.whatsapp(s.phone, '') : null),
                  const SizedBox(width: 8),
                  _act(Icons.sms_rounded, 'SMS', AppColors.teal, okPhone ? () => Messenger.sms(s.phone, '') : null),
                ]),
              ]),
            ),
            SectionTitle(S.t('Details', 'تفصیلات')),
            AppCard(
              child: Column(children: [
                _row(context, S.t('Enrollment No', 'انرولمنٹ نمبر'), s.enroll),
                _row(context, S.t('B-Form No', 'ب فارم نمبر'), s.bform),
                _row(context, S.t('Father CNIC', 'والد کا شناختی کارڈ'), s.cnic),
                _row(context, S.t('Group', 'گروپ'), s.group),
                _row(context, S.t('Subjects', 'مضامین'), s.subjects.join(', ')),
                _row(context, S.t('Admission', 'داخلہ'), s.admission),
                _row(context, S.t('Address', 'پتہ'), s.address),
                _row(context, S.t('Mobile', 'موبائل'), s.phone),
                const Divider(),
                Row(children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () async {
                        final v = await askText(context, S.t('Mobile number', 'موبائل نمبر'), s.phone, type: TextInputType.phone);
                        if (v != null) {
                          s.phone = v;
                          st.updateStudent();
                        }
                      },
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: Text(S.t('Edit number', 'نمبر تبدیل کریں')),
                    ),
                  ),
                ]),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(S.t('This number is not on WhatsApp (use SMS)', 'اس نمبر پر واٹس ایپ نہیں (ایس ایم ایس استعمال کریں)'),
                      style: const TextStyle(fontSize: 13)),
                  value: s.noWa,
                  onChanged: (v) {
                    s.noWa = v;
                    st.updateStudent();
                  },
                ),
              ]),
            ),
            SectionTitle(S.t('Attendance (session)', 'حاضری (پورا سیشن)')),
            AppCard(
              child: ov.total == 0
                  ? Text(S.t('No attendance recorded yet.', 'ابھی کوئی حاضری درج نہیں۔'))
                  : Row(children: [
                      DonutChart(
                        size: 110,
                        values: [ov.p.toDouble(), ov.a.toDouble(), ov.l.toDouble()],
                        colors: const [AppColors.present, AppColors.absent, AppColors.leave],
                        centerText: '${ov.pct.toStringAsFixed(0)}%',
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          LegendDot(AppColors.present, '${S.t('Present', 'حاضر')}: ${ov.p}'),
                          const SizedBox(height: 6),
                          LegendDot(AppColors.absent, '${S.t('Absent', 'غیر حاضر')}: ${ov.a}'),
                          const SizedBox(height: 6),
                          LegendDot(AppColors.leave, '${S.t('Leave', 'رخصت')}: ${ov.l}'),
                        ]),
                      ),
                    ]),
            ),
            if (monthStats.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final e in monthStats.reversed)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                        child: Text('${D.monthName(int.parse(e.key.substring(5, 7)))} ${e.key.substring(0, 4)}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      Text('${e.value.pct.toStringAsFixed(0)}%',
                          style: TextStyle(fontWeight: FontWeight.w800, color: pctColor(e.value.pct, warn: st.iv('alertPct').toDouble()))),
                    ]),
                    const SizedBox(height: 6),
                    PctBar(e.value.pct, pctColor(e.value.pct, warn: st.iv('alertPct').toDouble())),
                    const SizedBox(height: 6),
                    Row(children: [
                      Text('${S.t('P', 'ح')}: ${e.value.p}', style: const TextStyle(fontSize: 12, color: AppColors.present, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 14),
                      Text('${S.t('A', 'غ')}: ${e.value.a}', style: const TextStyle(fontSize: 12, color: AppColors.absent, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 14),
                      Text('${S.t('L', 'ر')}: ${e.value.l}', style: const TextStyle(fontSize: 12, color: AppColors.leave, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('${monthDays[e.key] ?? 0} ${S.t('days', 'دن')}', style: TextStyle(fontSize: 12, color: mutedText(context))),
                    ]),
                  ]),
                ),
            ],
            SectionTitle(S.t('Tests', 'ٹیسٹ')),
            if (myTests.isEmpty)
              AppCard(child: Text(S.t('No tests yet.', 'ابھی کوئی ٹیسٹ نہیں۔')))
            else
              for (final t in myTests) _testRow(context, t),
            const SizedBox(height: 16),
            PdfActions(
              fileName: 'Student_${s.roll}_${s.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.pdf',
              build: () => PdfReports.student(s),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: ov.total == 0
                  ? null
                  : () {
                      final ms = Analytics.month(st, now.year, now.month);
                      StudentStat? x;
                      for (final e in ms.stats) {
                        if (e.s.id == s.id) x = e;
                      }
                      if (x == null || x.total == 0) {
                        toast(context, S.t('No attendance recorded this month', 'اس مہینے کی حاضری درج نہیں'));
                        return;
                      }
                      final xs = x;
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SendScreen(
                            title: S.t('Send to parent', 'والدین کو بھیجیں'),
                            students: [s],
                            message: (_) => Messages.monthly(xs, now.year, now.month),
                          ),
                        ),
                      );
                    },
              icon: const Icon(Icons.send_rounded),
              label: Text(S.t("Send this month's attendance to parent", 'اس مہینے کی حاضری والدین کو بھیجیں')),
            ),
          ]),
        );
      },
    );
  }

  Widget _testRow(BuildContext context, TestExam t) {
    final s = student;
    final ab = t.absent.contains(s.id);
    final m = t.marks[s.id];
    final fail = m != null && m < t.passMark;
    String f(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
    final subj = t.subject == 'ALL' ? S.t('All', 'سب') : t.subject;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
            Text('$subj  •  ${testTypeLabel(t.type)}  •  ${D.pretty(D.parse(t.date))}',
                style: TextStyle(fontSize: 11.5, color: mutedText(context))),
          ]),
        ),
        const SizedBox(width: 10),
        if (ab)
          Pill(S.t('Absent', 'غیر حاضر'), AppColors.absent)
        else if (m == null)
          Pill('-', Colors.blueGrey)
        else
          Text('${f(m)} / ${f(t.total)}', style: TextStyle(fontWeight: FontWeight.w800, color: fail ? AppColors.absent : AppColors.present)),
      ]),
    );
  }
}
