import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../screens/student_detail_screen.dart';
import '../services/pdf_reports.dart';
import '../services/store.dart';
import '../services/subject_analytics.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'charts.dart';
import 'common.dart';
import 'pdf_actions.dart';

/// رپورٹس میں "Subject" ٹیب: مضمون وار حاضری کی مکمل رپورٹ
class SubjectReportView extends StatefulWidget {
  final int year;
  final int month;
  const SubjectReportView({super.key, required this.year, required this.month});

  @override
  State<SubjectReportView> createState() => _SubjectReportViewState();
}

class _SubjectReportViewState extends State<SubjectReportView> {
  final Store st = Store.instance;
  String _sel = 'ALL';

  String _name(String c) => S.ur ? Subjects.ur(c) : Subjects.en(c);

  List<String> get _codes {
    final codes = <String>{};
    for (final s in st.active) {
      codes.addAll(s.subjects);
    }
    return Subjects.order.where(codes.contains).toList()..addAll(codes.where((c) => !Subjects.order.contains(c)));
  }

  @override
  Widget build(BuildContext context) {
    final y = widget.year, m = widget.month;
    final codes = _codes;
    if (_sel != 'ALL' && !codes.contains(_sel)) _sel = 'ALL';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final c in ['ALL', ...codes])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6, top: 6),
              child: ChoiceChip(
                label: Text(c == 'ALL' ? S.t('All subjects', 'تمام مضامین') : _name(c)),
                selected: _sel == c,
                onSelected: (_) => setState(() => _sel = c),
              ),
            ),
        ]),
      ),
      if (_sel == 'ALL') ..._overview(context, y, m) else ..._detail(context, y, m, _sel),
    ]);
  }

  // ---------- تمام مضامین ----------
  List<Widget> _overview(BuildContext context, int y, int m) {
    final list = SubjectAnalytics.overview(st, y, m);
    if (list.isEmpty) {
      return [
        EmptyState(Icons.menu_book_outlined,
            S.t('No subject-wise attendance recorded in this month.', 'اس مہینے سبجیکٹ وائز حاضری درج نہیں۔')),
      ];
    }
    final alert = st.iv('alertPct').toDouble();
    return [
      SectionTitle(S.t('Subjects summary', 'مضامین کا خلاصہ')),
      for (final x in list)
        AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          onTap: () => setState(() => _sel = x.subject),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text('${x.subject} • ${_name(x.subject)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15), overflow: TextOverflow.ellipsis),
              ),
              Text('${x.avgPct.toStringAsFixed(0)}%',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: pctColor(x.avgPct, warn: alert))),
            ]),
            const SizedBox(height: 8),
            PctBar(x.avgPct, pctColor(x.avgPct, warn: alert)),
            const SizedBox(height: 8),
            Row(children: [
              Text('${x.sessions} ${S.t('periods', 'پیریڈ')}', style: TextStyle(fontSize: 12, color: mutedText(context))),
              const Spacer(),
              Text('${S.t('P', 'ح')}: ${x.totalP}', style: const TextStyle(fontSize: 12, color: AppColors.present, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Text('${S.t('A', 'غ')}: ${x.totalA}', style: const TextStyle(fontSize: 12, color: AppColors.absent, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Text('${S.t('L', 'ر')}: ${x.totalL}', style: const TextStyle(fontSize: 12, color: AppColors.leave, fontWeight: FontWeight.w700)),
            ]),
          ]),
        ),
      const SizedBox(height: 10),
      PdfActions(
        fileName: 'Subject_Attendance_Summary_${D.monthEn(m)}_$y.pdf',
        build: () => PdfReports.subjectOverview(y, m, SubjectAnalytics.overview(st, y, m)),
      ),
    ];
  }

  // ---------- ایک مضمون ----------
  List<Widget> _detail(BuildContext context, int y, int m, String code) {
    final sm = SubjectAnalytics.month(st, y, m, code);
    if (sm.sessions == 0) {
      return [
        EmptyState(Icons.menu_book_outlined,
            S.t('No attendance of ${_name(code)} in this month.', '${_name(code)} کی اس مہینے حاضری درج نہیں۔')),
      ];
    }
    final alert = st.iv('alertPct').toDouble();
    final days = sm.ms.days;
    final absent = sm.mostAbsent(10);
    final present = sm.mostPresent(10);
    final low = sm.below(alert);
    return [
      const SizedBox(height: 8),
      AppCard(
        child: Row(children: [
          DonutChart(
            size: 124,
            values: [sm.totalP.toDouble(), sm.totalA.toDouble(), sm.totalL.toDouble()],
            colors: const [AppColors.present, AppColors.absent, AppColors.leave],
            centerText: '${sm.avgPct.toStringAsFixed(0)}%',
            subText: S.t('average', 'اوسط حاضری'),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${sm.sessions} ${S.t('periods held', 'پیریڈ ہوئے')}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 10),
              LegendDot(AppColors.present, '${S.t('Present', 'حاضر')}: ${sm.totalP}'),
              const SizedBox(height: 6),
              LegendDot(AppColors.absent, '${S.t('Absent', 'غیر حاضر')}: ${sm.totalA}'),
              const SizedBox(height: 6),
              LegendDot(AppColors.leave, '${S.t('Leave', 'رخصت')}: ${sm.totalL}'),
            ]),
          ),
        ]),
      ),
      SectionTitle(S.t('Daily graph', 'روزانہ گراف')),
      AppCard(
        child: Column(children: [
          StackedBarChart(
            labels: [for (final d in days) '${D.parse(d).day}'],
            series: [
              [for (final d in days) (sm.ms.dayP[d] ?? 0).toDouble()],
              [for (final d in days) (sm.ms.dayL[d] ?? 0).toDouble()],
              [for (final d in days) (sm.ms.dayA[d] ?? 0).toDouble()],
            ],
            colors: const [AppColors.present, AppColors.leave, AppColors.absent],
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 14, children: [
            LegendDot(AppColors.present, S.t('Present', 'حاضر')),
            LegendDot(AppColors.leave, S.t('Leave', 'رخصت')),
            LegendDot(AppColors.absent, S.t('Absent', 'غیر حاضر')),
          ]),
        ]),
      ),
      SectionTitle(S.t('Most absent in this subject', 'اس مضمون میں سب سے زیادہ غیر حاضر')),
      if (absent.isEmpty)
        AppCard(child: Text(S.t('No absences this month.', 'اس مہینے کوئی غیر حاضری نہیں۔')))
      else
        for (var i = 0; i < absent.length; i++) _row(context, i + 1, absent[i], absentMode: true),
      SectionTitle(S.t('Most regular in this subject', 'اس مضمون میں سب سے زیادہ حاضر')),
      for (var i = 0; i < present.length; i++) _row(context, i + 1, present[i], absentMode: false),
      if (low.isNotEmpty) ...[
        SectionTitle('${S.t('Below', 'کم از')} ${alert.toStringAsFixed(0)}% (${low.length})'),
        for (final x in low.take(15)) _row(context, 0, x, absentMode: false),
      ],
      const SizedBox(height: 16),
      PdfActions(
        fileName: 'Subject_${code}_${D.monthEn(m)}_$y.pdf',
        build: () => PdfReports.subjectAttendance(SubjectAnalytics.month(st, y, m, code)),
      ),
    ];
  }

  Widget _row(BuildContext context, int n, SubjStat x, {required bool absentMode}) {
    final alert = st.iv('alertPct').toDouble();
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentDetailScreen(student: x.s))),
      child: Row(children: [
        if (n > 0) SizedBox(width: 26, child: Text('$n', style: TextStyle(fontWeight: FontWeight.w800, color: mutedText(context)))),
        Avatar(x.s, size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x.s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis),
            Text('${S.t('Roll', 'رول')} ${x.s.roll}', style: TextStyle(fontSize: 11.5, color: mutedText(context))),
            const SizedBox(height: 4),
            PctBar(x.pct, pctColor(x.pct, warn: alert), height: 5),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(absentMode ? '${x.a} ${S.t('absent', 'غیر حاضر')}' : '${x.pct.toStringAsFixed(0)}%',
              style: TextStyle(fontWeight: FontWeight.w800, color: absentMode ? AppColors.absent : pctColor(x.pct, warn: alert))),
          Text(absentMode ? '${x.pct.toStringAsFixed(0)}%' : '${x.p}/${x.total}',
              style: TextStyle(fontSize: 11, color: mutedText(context))),
        ]),
      ]),
    );
  }
}
