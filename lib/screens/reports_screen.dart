import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../models/student.dart';
import '../services/analytics.dart';
import '../services/messages.dart';
import '../services/pdf_reports.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/pdf_actions.dart';
import '../widgets/subject_report_view.dart';
import 'send_screen.dart';
import 'student_detail_screen.dart';
import 'test_detail_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final Store st = Store.instance;
  late int _y;
  late int _m;
  int _tab = 0;
  bool _allTime = false;
  String _rType = 'all';
  String _rSubj = 'ALL';
  bool _showAll = false;
  String _feeGroup = 'ALL';
  String _attGroup = 'ALL';
  String _resultGroup = 'ALL';

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _y = n.year;
    _m = n.month;
    final ds = st.dates;
    if (ds.isNotEmpty && st.datesInMonth(_y, _m).isEmpty) {
      final last = D.parse(ds.last);
      _y = last.year;
      _m = last.month;
    }
  }

  void _shift(int delta) {
    setState(() {
      var m = _m + delta;
      var y = _y;
      if (m < 1) {
        m = 12;
        y--;
      } else if (m > 12) {
        m = 1;
        y++;
      }
      _y = y;
      _m = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        return Scaffold(
          appBar: appBar(context, S.t('Reports', 'رپورٹس'), back: false),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 28), children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final item in const [(0, 'Attendance'), (1, 'Results'), (2, 'Subject'), (3, 'Fees')])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: _tab == item.$1,
                      onSelected: (_) => setState(() => _tab = item.$1),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            if (_tab != 3 && (_tab != 1 || !_allTime)) _monthBar(context),
            if (_tab == 0) ..._attendance(context)
            else if (_tab == 1) ..._results(context)
            else if (_tab == 2) SubjectReportView(year: _y, month: _m)
            else ..._feeReport(context),
          ]),
        );
      },
    );
  }

  Widget _monthBar(BuildContext context) {
    final now = DateTime.now();
    final atEnd = _y > now.year || (_y == now.year && _m >= now.month);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(children: [
        IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(
          child: Center(
            child: Text('${D.monthName(_m)} $_y', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
        IconButton(onPressed: atEnd ? null : () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
      ]),
    );
  }

  // ================= حاضری رپورٹ =================
  List<Widget> _attendance(BuildContext context) {
    final ms = Analytics.month(st, _y, _m, group: _attGroup);
    if (ms.days.isEmpty) {
      return [EmptyState(Icons.event_busy_rounded, S.t('No attendance recorded in this month.', 'اس مہینے کی کوئی حاضری درج نہیں۔'))];
    }
    final alert = st.iv('alertPct').toDouble();
    final labels = [for (final d in ms.days) '${D.parse(d).day}'];
    final absent = ms.mostAbsent(10);
    final present = ms.mostPresent(10);
    final low = ms.below(alert);
    final fileName = 'Attendance_${D.monthEn(_m)}_$_y.pdf';
    final groups = <String>{for (final s in st.active) s.group}.where((g) => g.trim().isNotEmpty).toList()..sort();
    return [
      if (groups.isNotEmpty) SizedBox(height: 42, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final group in ['ALL', ...groups])
          Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(
            label: Text(group == 'ALL' ? 'All Classes' : group),
            selected: _attGroup == group,
            onSelected: (_) => setState(() => _attGroup = group),
          )),
      ])),
      const SizedBox(height: 12),
      AppCard(
        child: Row(children: [
          DonutChart(
            size: 124,
            values: [ms.totalP.toDouble(), ms.totalA.toDouble(), ms.totalL.toDouble()],
            colors: const [AppColors.present, AppColors.absent, AppColors.leave],
            centerText: '${ms.avgPct.toStringAsFixed(0)}%',
            subText: S.t('average', 'اوسط حاضری'),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${ms.days.length} ${S.t('working days', 'کام کے دن')}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 10),
              LegendDot(AppColors.present, '${S.t('Present', 'حاضر')}: ${ms.totalP}'),
              const SizedBox(height: 6),
              LegendDot(AppColors.absent, '${S.t('Absent', 'غیر حاضر')}: ${ms.totalA}'),
              const SizedBox(height: 6),
              LegendDot(AppColors.leave, '${S.t('Leave', 'رخصت')}: ${ms.totalL}'),
            ]),
          ),
        ]),
      ),
      SectionTitle(S.t('Daily graph', 'روزانہ گراف')),
      AppCard(
        child: Column(children: [
          StackedBarChart(
            labels: labels,
            series: [
              [for (final d in ms.days) (ms.dayP[d] ?? 0).toDouble()],
              [for (final d in ms.days) (ms.dayL[d] ?? 0).toDouble()],
              [for (final d in ms.days) (ms.dayA[d] ?? 0).toDouble()],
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
      SectionTitle(S.t('Most absent students', 'سب سے زیادہ غیر حاضر')),
      if (absent.isEmpty)
        AppCard(child: Text(S.t('No absences this month.', 'اس مہینے کوئی غیر حاضری نہیں۔')))
      else
        for (var i = 0; i < absent.length; i++) _statRow(context, i + 1, absent[i], absentMode: true),
      SectionTitle(S.t('Most regular students', 'سب سے زیادہ حاضر')),
      for (var i = 0; i < present.length; i++) _statRow(context, i + 1, present[i], absentMode: false),
      if (low.isNotEmpty) ...[
        SectionTitle('${S.t('Below', 'کم از')} ${alert.toStringAsFixed(0)}% (${low.length})'),
        for (final x in low.take(15)) _statRow(context, 0, x, absentMode: false),
      ],
      const SizedBox(height: 16),
      PdfActions(fileName: fileName, build: () => PdfReports.attendance(Analytics.month(st, _y, _m))),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () {
          final map = {for (final x in ms.stats) x.s.id: x};
          final y = _y, m = _m;
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => SendScreen(
                title: S.t('Send attendance to parents', 'والدین کو حاضری رپورٹ'),
                students: [for (final x in ms.stats) x.s],
                message: (s) => Messages.monthly(map[s.id]!, y, m),
              ),
            ),
          );
        },
        icon: const Icon(Icons.send_rounded),
        label: Text(S.t('Send to parents (WhatsApp / SMS)', 'والدین کو بھیجیں (واٹس ایپ / ایس ایم ایس)')),
      ),
    ];
  }

  List<Widget> _subjectAttendanceReport(BuildContext context) {
    final records = <MapEntry<String, Map<String, String>>>[];
    for (final e in st.subjectAtt.entries) {
      final parts = e.key.split('|');
      if (parts.length != 3) continue;
      if (!D.sameMonth(parts[0], _y, _m)) continue;
      records.add(e);
    }
    records.sort((a, b) => a.key.compareTo(b.key));
    if (records.isEmpty) return [const EmptyState(Icons.menu_book_outlined, 'No subject-wise attendance recorded for this month.')];
    final out = <Widget>[];
    for (final e in records) {
      final parts = e.key.split('|');
      var p = 0, a = 0, l = 0;
      for (final value in e.value.values) {
        final code = value.split('|').first;
        if (code == 'P') p++; else if (code == 'A') a++; else if (code == 'L') l++;
      }
      out.add(AppCard(margin: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${Subjects.en(parts[1])} • Period ${parts[2]}', style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(parts[0], style: TextStyle(color: mutedText(context), fontSize: 12)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text('Present: $p', style: const TextStyle(color: AppColors.present, fontWeight: FontWeight.w700))),
          Expanded(child: Text('Absent: $a', style: const TextStyle(color: AppColors.absent, fontWeight: FontWeight.w700))),
          Expanded(child: Text('Leave: $l', style: const TextStyle(color: AppColors.leave, fontWeight: FontWeight.w700))),
        ]),
      ])));
    }
    return out;
  }

  List<Widget> _feeReport(BuildContext context) {
    final groups = <String>{for (final s in st.active) s.group}.where((g) => g.trim().isNotEmpty).toList()..sort();
    final students = st.active.where((s) => _feeGroup == 'ALL' || s.group == _feeGroup).toList();
    final paid = students.where((s) => s.feePaid).toList()..sort((a, b) => a.roll.compareTo(b.roll));
    final due = students.where((s) => !s.feePaid).toList()..sort((a, b) => a.roll.compareTo(b.roll));
    final amount = paid.fold<double>(0, (sum, s) => sum + s.feeAmount);
    return [
      if (groups.isNotEmpty) SizedBox(height: 42, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final group in ['ALL', ...groups])
          Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(
            label: Text(group == 'ALL' ? 'All Classes' : group),
            selected: _feeGroup == group,
            onSelected: (_) => setState(() => _feeGroup = group),
          )),
      ])),
      AppCard(child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Fee Collection', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          Text('Collected amount: ${amount.toStringAsFixed(0)}', style: TextStyle(color: mutedText(context))),
        ])),
        Pill('${paid.length}/${students.length} Paid', AppColors.present),
      ])),
      SectionTitle('Fee Submitted (${paid.length})'),
      if (paid.isEmpty) const EmptyState(Icons.payments_outlined, 'No fee payments marked yet.'),
      for (final s in paid) _feeStudentRow(context, s, true),
      SectionTitle('Fee Pending (${due.length})'),
      if (due.isEmpty) const EmptyState(Icons.check_circle_outline, 'All students have submitted fee.'),
      for (final s in due) _feeStudentRow(context, s, false),
    ];
  }

  Widget _feeStudentRow(BuildContext context, Student s, bool paid) => AppCard(
    margin: const EdgeInsets.only(bottom: 7), padding: const EdgeInsets.all(9),
    child: Row(children: [
      Avatar(s, size: 40), const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        Text('Roll ${s.roll} • ${s.groupShort}', style: TextStyle(fontSize: 11, color: mutedText(context))),
      ])),
      Pill(paid ? 'Paid' : 'Pending', paid ? AppColors.present : AppColors.absent),
      IconButton(
        tooltip: paid ? 'Mark fee pending' : 'Mark fee paid',
        onPressed: () { s.feePaid = !s.feePaid; if (!s.feePaid) { s.feeDate = ''; } else { s.feeDate = D.key(D.today()); } st.updateStudent(); },
        icon: Icon(paid ? Icons.undo_rounded : Icons.check_circle_outline_rounded),
      ),
    ]),
  );

  Widget _statRow(BuildContext context, int n, StudentStat x, {required bool absentMode}) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentDetailScreen(student: x.s))),
      child: Row(children: [
        if (n > 0)
          SizedBox(width: 26, child: Text('$n', style: TextStyle(fontWeight: FontWeight.w800, color: mutedText(context)))),
        Avatar(x.s, size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x.s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis),
            Text('${S.t('Roll', 'رول')} ${x.s.roll}', style: TextStyle(fontSize: 11.5, color: mutedText(context))),
            const SizedBox(height: 4),
            PctBar(x.pct, pctColor(x.pct, warn: st.iv('alertPct').toDouble()), height: 5),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(absentMode ? '${x.a} ${S.t('absent', 'غیر حاضر')}' : '${x.pct.toStringAsFixed(0)}%',
              style: TextStyle(fontWeight: FontWeight.w800, color: absentMode ? AppColors.absent : pctColor(x.pct))),
          Text(absentMode ? '${x.pct.toStringAsFixed(0)}%' : '${x.p}/${x.total}',
              style: TextStyle(fontSize: 11, color: mutedText(context))),
        ]),
      ]),
    );
  }

  // ================= رزلٹ رپورٹ =================
  List<Widget> _results(BuildContext context) {
    final used = <String>{};
    for (final t in st.tests) {
      used.add(t.subject);
    }
    final subjects = ['ALL', ...Subjects.order.where(used.contains)];
    final tests = st.tests.where((t) {
      if (!_allTime && !D.sameMonth(t.date, _y, _m)) return false;
      if (_rType != 'all' && t.type != _rType) return false;
      if (_rSubj != 'ALL' && t.subject != _rSubj) return false;
      return true;
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final resultGroups = <String>{for (final s in st.active) s.group}.where((g) => g.trim().isNotEmpty).toList()..sort();
    final filters = <Widget>[
      if (resultGroups.isNotEmpty) SizedBox(height: 42, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final group in ['ALL', ...resultGroups])
          Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(
            label: Text(group == 'ALL' ? 'All Classes' : group),
            selected: _resultGroup == group,
            onSelected: (_) => setState(() => _resultGroup = group),
          )),
      ])),
      const SizedBox(height: 10),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: FilterChip(
              label: Text(S.t('All time', 'تمام وقت')),
              selected: _allTime,
              onSelected: (v) => setState(() => _allTime = v),
            ),
          ),
          for (final f in ['all', ...kTestTypes])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ChoiceChip(
                label: Text(f == 'all' ? S.t('All types', 'تمام اقسام') : testTypeLabel(f)),
                selected: _rType == f,
                onSelected: (_) => setState(() => _rType = f),
              ),
            ),
        ]),
      ),
      SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final c in subjects)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6, top: 4),
              child: ChoiceChip(
                label: Text(c == 'ALL' ? S.t('All subjects', 'تمام مضامین') : (S.ur ? Subjects.ur(c) : Subjects.en(c))),
                selected: _rSubj == c,
                onSelected: (_) => setState(() => _rSubj = c),
              ),
            ),
        ]),
      ),
    ];

    if (tests.isEmpty) {
      return [
        ...filters,
        EmptyState(Icons.emoji_events_outlined, S.t('No tests match these filters.', 'ان فلٹرز میں کوئی ٹیسٹ نہیں۔')),
      ];
    }

    final sum = Results.build(st, tests, group: _resultGroup);
    final ranked = sum.ranked;
    final failed = sum.failed;
    final gc = sum.gradeCount;
    final period = _allTime ? S.t('All tests', 'تمام ٹیسٹ') : '${D.monthName(_m)} $_y';
    final periodEn = _allTime ? 'All tests' : '${D.monthEn(_m)} $_y';
    final typeEn = _rType == 'all' ? 'All types' : testTypeLabel(_rType, en: true);
    final subjEn = _rSubj == 'ALL' ? 'All subjects' : Subjects.en(_rSubj);
    final fileName = 'Result_Report_${_allTime ? 'All' : '${D.monthEn(_m)}_$_y'}.pdf';
    final shown = _showAll ? ranked : ranked.take(10).toList();

    return [
      ...filters,
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.25,
        children: [
          StatTile(icon: Icons.assignment_rounded, value: '${tests.length}', label: S.t('Tests', 'ٹیسٹ'), color: AppColors.indigo),
          StatTile(icon: Icons.percent_rounded, value: '${sum.avgPct.toStringAsFixed(0)}%', label: S.t('Class average', 'کلاس اوسط'), color: AppColors.teal),
          StatTile(icon: Icons.verified_rounded, value: '${sum.passPct.toStringAsFixed(0)}%', label: S.t('Pass rate', 'پاس شرح'), color: AppColors.present),
        ],
      ),
      if (ranked.isNotEmpty) ...[
        SectionTitle(S.t('Toppers', 'ٹاپرز')),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final r in sum.toppers)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: AppCard(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                  color: r.rank == 1 ? AppColors.gold.withOpacity(0.18) : null,
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentDetailScreen(student: r.s))),
                  child: Column(children: [
                    Icon(Icons.emoji_events_rounded, color: r.rank == 1 ? AppColors.gold : (r.rank == 2 ? Colors.blueGrey : const Color(0xFFB87333))),
                    const SizedBox(height: 6),
                    Avatar(r.s, size: 56),
                    const SizedBox(height: 8),
                    Text(r.s.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('${r.pct.toStringAsFixed(1)}%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.present)),
                    Text('${S.t('Pos', 'پوزیشن')} ${r.rank}', style: TextStyle(fontSize: 11, color: mutedText(context))),
                  ]),
                ),
              ),
            ),
        ]),
        SectionTitle(S.t('Grade distribution', 'گریڈ کی تقسیم')),
        AppCard(
          child: StackedBarChart(
            labels: kGrades,
            series: [[for (final g in kGrades) (gc[g] ?? 0).toDouble()]],
            colors: const [AppColors.indigo],
            height: 160,
          ),
        ),
        SectionTitle('${S.t('Failed students', 'فیل ہونے والے')} (${failed.length})'),
        if (failed.isEmpty)
          AppCard(child: Text(S.t('No failed students.', 'کوئی طالب علم فیل نہیں۔')))
        else
          for (final r in failed.take(20)) _resultRow(context, r, failedStyle: true),
        SectionTitle(S.t('Ranking', 'رینکنگ')),
        for (final r in shown) _resultRow(context, r),
        if (ranked.length > 10)
          TextButton(
            onPressed: () => setState(() => _showAll = !_showAll),
            child: Text(_showAll ? S.t('Show less', 'کم دکھائیں') : '${S.t('Show all', 'سب دکھائیں')} (${ranked.length})'),
          ),
      ] else
        EmptyState(Icons.edit_note_rounded, S.t('Marks are not entered yet.', 'ابھی نمبر درج نہیں ہوئے۔')),
      const SizedBox(height: 14),
      PdfActions(
        fileName: fileName,
        build: () => PdfReports.results(
          title: 'Result Report - $periodEn',
          filterLine: '$typeEn  |  $subjEn',
          tests: tests,
          sum: sum,
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: ranked.isEmpty
            ? null
            : () {
                final map = {for (final r in sum.rows) r.s.id: r};
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SendScreen(
                      title: S.t('Send results to parents', 'والدین کو نتیجہ بھیجیں'),
                      students: [for (final r in ranked) r.s],
                      message: (s) => Messages.results(map[s.id]!, period),
                    ),
                  ),
                );
              },
        icon: const Icon(Icons.send_rounded),
        label: Text(S.t('Send to parents (WhatsApp / SMS)', 'والدین کو بھیجیں (واٹس ایپ / ایس ایم ایس)')),
      ),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: () {
          // پہلے ٹیسٹ کی تفصیل
          Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TestDetailScreen(testId: tests.last.id)));
        },
        icon: const Icon(Icons.open_in_new_rounded, size: 18),
        label: Text(S.t('Open latest test', 'تازہ ترین ٹیسٹ کھولیں')),
      ),
    ];
  }

  Widget _resultRow(BuildContext context, ResultRow r, {bool failedStyle = false}) {
    final bad = !r.pass;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentDetailScreen(student: r.s))),
      child: Row(children: [
        SizedBox(width: 28, child: Text('${r.rank}', style: TextStyle(fontWeight: FontWeight.w800, color: mutedText(context)))),
        Avatar(r.s, size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis),
            Text('${S.t('Roll', 'رول')} ${r.s.roll}  •  ${r.tests} ${S.t('tests', 'ٹیسٹ')}',
                style: TextStyle(fontSize: 11.5, color: mutedText(context))),
            const SizedBox(height: 4),
            PctBar(r.pct, bad ? AppColors.absent : AppColors.present, height: 5),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${r.pct.toStringAsFixed(1)}%', style: TextStyle(fontWeight: FontWeight.w800, color: bad ? AppColors.absent : null)),
          Text(r.grade, style: TextStyle(fontSize: 11, color: mutedText(context), fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }
}
