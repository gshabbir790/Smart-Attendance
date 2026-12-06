import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../services/analytics.dart';
import '../services/messages.dart';
import '../services/pdf_reports.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import '../widgets/pdf_actions.dart';
import 'marks_screen.dart';
import 'send_screen.dart';
import 'tests_screen.dart';

class TestDetailScreen extends StatelessWidget {
  final String testId;
  const TestDetailScreen({super.key, required this.testId});

  String _f(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final st = Store.instance;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final t = st.testById(testId);
        if (t == null) {
          return Scaffold(appBar: appBar(context, S.t('Test', 'ٹیسٹ')), body: EmptyState(Icons.error_outline, S.t('Test deleted', 'ٹیسٹ حذف ہو گیا')));
        }
        final sum = Results.single(st, t);
        final ranked = sum.ranked;
        final el = st.eligible(t);
        final absentList = el.where((s) => t.absent.contains(s.id)).toList();
        final pending = el.where((s) => !t.marks.containsKey(s.id) && !t.absent.contains(s.id)).toList();
        final marks = t.marks.values.toList();
        final hi = marks.isEmpty ? 0.0 : marks.reduce((a, b) => a > b ? a : b);
        final lo = marks.isEmpty ? 0.0 : marks.reduce((a, b) => a < b ? a : b);
        final subj = t.subject == 'ALL' ? S.t('All subjects', 'تمام مضامین') : (S.ur ? Subjects.ur(t.subject) : Subjects.en(t.subject));
        final fileName = 'Result_${t.title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}_${t.date}.pdf';
        return Scaffold(
          appBar: appBar(context, t.title, actions: [
            IconButton(
              onPressed: () async {
                final r = await showTestSheet(context, existing: t);
                if (r != null) st.testChanged();
              },
              icon: const Icon(Icons.edit_rounded),
            ),
            IconButton(
              onPressed: () async {
                final ok = await confirm(context, S.t('Delete test?', 'ٹیسٹ حذف کریں؟'),
                    S.t('Marks of this test will be deleted.', 'اس ٹیسٹ کے تمام نمبر حذف ہو جائیں گے۔'),
                    ok: S.t('Delete', 'حذف'));
                if (ok) {
                  st.deleteTest(t.id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ]),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 28), children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill(subj, AppColors.indigo, icon: Icons.menu_book_rounded),
                  Pill(testTypeLabel(t.type), AppColors.teal),
                  Pill(D.pretty(D.parse(t.date)), AppColors.leave, icon: Icons.calendar_today_rounded),
                ]),
                const SizedBox(height: 12),
                Text('${S.t('Total marks', 'کل نمبر')}: ${_f(t.total)}   •   ${S.t('Pass marks', 'پاس نمبر')}: ${_f(t.passMark)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MarksScreen(testId: t.id))),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(S.t('Enter / edit marks', 'نمبر درج / ترمیم کریں')),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                StatTile(icon: Icons.percent_rounded, value: '${sum.avgPct.toStringAsFixed(0)}%', label: S.t('Average', 'اوسط'), color: AppColors.indigo),
                StatTile(icon: Icons.verified_rounded, value: '${sum.passPct.toStringAsFixed(0)}%', label: S.t('Pass rate', 'پاس شرح'), color: AppColors.present),
                StatTile(icon: Icons.close_rounded, value: '${sum.failed.length}', label: S.t('Failed', 'فیل'), color: AppColors.absent),
                StatTile(icon: Icons.trending_up_rounded, value: _f(hi), label: S.t('Highest', 'زیادہ سے زیادہ'), color: AppColors.teal),
                StatTile(icon: Icons.trending_down_rounded, value: _f(lo), label: S.t('Lowest', 'کم سے کم'), color: AppColors.leave),
                StatTile(icon: Icons.person_off_rounded, value: '${absentList.length}', label: S.t('Absent', 'غیر حاضر'), color: AppColors.absent),
              ],
            ),
            const SizedBox(height: 14),
            PdfActions(
              fileName: fileName,
              build: () => PdfReports.results(
                title: 'Test Result - ${t.title}',
                filterLine: '${testTypeLabel(t.type, en: true)} test  |  ${D.prettyEn(D.parse(t.date))}',
                tests: [t],
                sum: sum,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: ranked.isEmpty
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SendScreen(
                            title: S.t('Send results to parents', 'والدین کو نتیجہ بھیجیں'),
                            students: el,
                            message: (s) {
                              ResultRow? row;
                              for (final r in sum.rows) {
                                if (r.s.id == s.id) row = r;
                              }
                              return Messages.test(s, t, row);
                            },
                          ),
                        ),
                      ),
              icon: const Icon(Icons.send_rounded),
              label: Text(S.t('Send result to parents (WhatsApp / SMS)', 'والدین کو نتیجہ بھیجیں (واٹس ایپ / ایس ایم ایس)')),
            ),
            if (ranked.isNotEmpty) ...[
              SectionTitle(S.t('Position list', 'پوزیشن لسٹ')),
              for (final r in ranked)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  color: r.rank == 1 ? AppColors.gold.withOpacity(0.16) : null,
                  child: Row(children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: r.rank <= 3 ? AppColors.gold : softFill(context),
                      ),
                      child: Text('${r.rank}', style: TextStyle(fontWeight: FontWeight.w800, color: r.rank <= 3 ? AppColors.navy : null)),
                    ),
                    const SizedBox(width: 10),
                    Avatar(r.s, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        PctBar(r.pct, r.pass ? AppColors.present : AppColors.absent, height: 5),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${_f(r.got)}/${_f(r.max)}', style: TextStyle(fontWeight: FontWeight.w800, color: r.pass ? null : AppColors.absent)),
                      Text('${r.grade} • ${r.pct.toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: mutedText(context))),
                    ]),
                  ]),
                ),
            ],
            if (absentList.isNotEmpty) ...[
              SectionTitle(S.t('Absent in test', 'ٹیسٹ میں غیر حاضر')),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final s in absentList) Pill('${s.roll} ${s.name}', AppColors.absent)]),
            ],
            if (pending.isNotEmpty) ...[
              SectionTitle('${S.t('Marks not entered', 'نمبر درج نہیں')} (${pending.length})'),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final s in pending) Pill('${s.roll} ${s.name}', Colors.blueGrey)]),
            ],
          ]),
        );
      },
    );
  }
}
