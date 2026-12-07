import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/exam.dart';
import '../models/student.dart';
import '../utils/dates.dart';
import 'analytics.dart';
import 'subject_analytics.dart';
import 'store.dart';

/// انگریزی PDF رپورٹس (بلٹ اِن فونٹ؛ نام انگریزی میں ہیں)
class PdfReports {
  static final _navy = PdfColor.fromInt(0xFF0F1F3D);
  static final _indigo = PdfColor.fromInt(0xFF2B4C9B);
  static final _green = PdfColor.fromInt(0xFF16A34A);
  static final _red = PdfColor.fromInt(0xFFE11D48);
  static final _amber = PdfColor.fromInt(0xFFF59E0B);
  static final _soft = PdfColor.fromInt(0xFFEEF2FA);

  static String t(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r < 256) b.writeCharCode(r);
    }
    return b.toString().trim();
  }

  static String f(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  static pw.Widget _banner(String title, String line) {
    final st = Store.instance;
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(color: _navy, borderRadius: pw.BorderRadius.circular(10)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(t(st.school).toUpperCase(),
            style: pw.TextStyle(color: PdfColors.white, fontSize: 15, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Text(t(title), style: pw.TextStyle(color: PdfColors.amber200, fontSize: 12, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Text(t(line), style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9)),
      ]),
    );
  }

  static pw.Widget _footer(pw.Context c) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 6),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text('${t(Store.instance.school)} - Smart Attendance', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
        pw.Text('Page ${c.pageNumber} / ${c.pagesCount}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
      ]),
    );
  }

  static pw.Widget _h(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(t(text), style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: _navy)),
      );

  static pw.Widget _kpi(String v, String l, PdfColor c) => pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.symmetric(horizontal: 3),
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: pw.BoxDecoration(color: _soft, borderRadius: pw.BorderRadius.circular(6)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(t(v), style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: c)),
            pw.Text(t(l), style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
          ]),
        ),
      );

  static pw.Widget _cell(String txt, {bool bold = false, PdfColor? color, double size = 8.5}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.2),
      child: pw.Text(
        t(txt),
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? PdfColors.black,
        ),
      ),
    );
  }

  static pw.Widget _table(
    List<String> head,
    List<List<String>> rows, {
    Map<int, pw.TableColumnWidth>? widths,
    PdfColor? Function(int row, int col)? colorOf,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.4),
      columnWidths: widths,
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: _navy),
          children: [for (final h in head) _cell(h, bold: true, color: PdfColors.white)],
        ),
        for (var i = 0; i < rows.length; i++)
          pw.TableRow(
            decoration: i.isOdd ? const pw.BoxDecoration(color: PdfColors.grey100) : null,
            children: [
              for (var j = 0; j < rows[i].length; j++)
                _cell(rows[i][j], color: colorOf?.call(i, j), bold: colorOf?.call(i, j) != null),
            ],
          ),
      ],
    );
  }

  static pw.Widget _dailyChart(MonthSummary m) {
    var maxV = 1;
    for (final d in m.days) {
      maxV = math.max(maxV, (m.dayP[d] ?? 0) + (m.dayA[d] ?? 0) + (m.dayL[d] ?? 0));
    }
    const h = 90.0;
    return pw.Column(children: [
      pw.SizedBox(
        height: h,
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          for (final d in m.days)
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 1.2),
                child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
                  pw.Container(height: (m.dayA[d] ?? 0) / maxV * h, color: _red),
                  pw.Container(height: (m.dayL[d] ?? 0) / maxV * h, color: _amber),
                  pw.Container(height: (m.dayP[d] ?? 0) / maxV * h, color: _green),
                ]),
              ),
            ),
        ]),
      ),
      pw.Container(height: 0.6, color: PdfColors.grey500),
      pw.SizedBox(height: 2),
      pw.Row(children: [
        for (final d in m.days)
          pw.Expanded(
            child: pw.Center(
              child: pw.Text('${D.parse(d).day}', style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey700)),
            ),
          ),
      ]),
      pw.SizedBox(height: 5),
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
        _legend(_green, 'Present'),
        pw.SizedBox(width: 12),
        _legend(_red, 'Absent'),
        pw.SizedBox(width: 12),
        _legend(_amber, 'Leave'),
      ]),
    ]);
  }

  static pw.Widget _legend(PdfColor c, String s) => pw.Row(children: [
        pw.Container(width: 8, height: 8, color: c),
        pw.SizedBox(width: 3),
        pw.Text(s, style: const pw.TextStyle(fontSize: 8)),
      ]);

  static String _absDates(StudentStat x) => x.absentDates.map((e) => '${D.parse(e).day}').join(', ');

  // ================== ماہانہ حاضری رپورٹ ==================
  static Future<Uint8List> attendance(MonthSummary m) async {
    final st = Store.instance;
    final alert = st.iv('alertPct').toDouble();
    final doc = pw.Document();
    final present = m.mostPresent(10);
    final absent = m.mostAbsent(10);
    final low = m.below(alert);

    final regRows = <List<String>>[];
    for (final x in m.stats) {
      regRows.add([
        '${x.s.roll}',
        x.s.name,
        x.s.father,
        '${x.p}',
        '${x.a}',
        '${x.l}',
        x.total == 0 ? '-' : '${f(x.pct)}%',
        _absDates(x),
      ]);
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: _footer,
      build: (ctx) => [
        _banner(
          'Monthly Attendance Report - ${D.monthEn(m.month)} ${m.year}',
          '${st.className}  |  Session ${st.sv('session')}  |  Generated ${D.prettyEn(DateTime.now())}',
        ),
        pw.SizedBox(height: 10),
        pw.Row(children: [
          _kpi('${m.days.length}', 'Working days', _indigo),
          _kpi('${f(m.avgPct)}%', 'Average attendance', _green),
          _kpi('${m.totalP}', 'Total present', _green),
          _kpi('${m.totalA}', 'Total absent', _red),
          _kpi('${m.totalL}', 'Total leave', _amber),
        ]),
        if (m.days.isNotEmpty) ...[
          _h('Daily attendance'),
          _dailyChart(m),
        ],
        _h('Most absent students (Top 10)'),
        absent.isEmpty
            ? pw.Text('No absences recorded.', style: const pw.TextStyle(fontSize: 9))
            : _table(
                ['#', 'Roll', 'Name', 'Father Name', 'Absent', 'Leave', 'Att. %'],
                [
                  for (var i = 0; i < absent.length; i++)
                    [
                      '${i + 1}',
                      '${absent[i].s.roll}',
                      absent[i].s.name,
                      absent[i].s.father,
                      '${absent[i].a}',
                      '${absent[i].l}',
                      '${f(absent[i].pct)}%',
                    ]
                ],
                widths: const {
                  0: pw.FixedColumnWidth(22),
                  1: pw.FixedColumnWidth(32),
                  2: pw.FlexColumnWidth(3),
                  3: pw.FlexColumnWidth(3),
                  4: pw.FixedColumnWidth(40),
                  5: pw.FixedColumnWidth(36),
                  6: pw.FixedColumnWidth(44),
                },
                colorOf: (r, c) => c == 4 ? _red : null,
              ),
        _h('Most regular students (Top 10)'),
        present.isEmpty
            ? pw.Text('No data.', style: const pw.TextStyle(fontSize: 9))
            : _table(
                ['#', 'Roll', 'Name', 'Father Name', 'Present', 'Absent', 'Att. %'],
                [
                  for (var i = 0; i < present.length; i++)
                    [
                      '${i + 1}',
                      '${present[i].s.roll}',
                      present[i].s.name,
                      present[i].s.father,
                      '${present[i].p}',
                      '${present[i].a}',
                      '${f(present[i].pct)}%',
                    ]
                ],
                widths: const {
                  0: pw.FixedColumnWidth(22),
                  1: pw.FixedColumnWidth(32),
                  2: pw.FlexColumnWidth(3),
                  3: pw.FlexColumnWidth(3),
                  4: pw.FixedColumnWidth(40),
                  5: pw.FixedColumnWidth(36),
                  6: pw.FixedColumnWidth(44),
                },
                colorOf: (r, c) => c == 6 ? _green : null,
              ),
        if (low.isNotEmpty) ...[
          _h('Attendance below ${f(alert)}% (${low.length} students)'),
          _table(
            ['Roll', 'Name', 'Father Name', 'Present', 'Absent', 'Att. %'],
            [
              for (final x in low)
                ['${x.s.roll}', x.s.name, x.s.father, '${x.p}', '${x.a}', '${f(x.pct)}%']
            ],
            widths: const {
              0: pw.FixedColumnWidth(32),
              1: pw.FlexColumnWidth(3),
              2: pw.FlexColumnWidth(3),
              3: pw.FixedColumnWidth(40),
              4: pw.FixedColumnWidth(36),
              5: pw.FixedColumnWidth(44),
            },
            colorOf: (r, c) => c == 5 ? _red : null,
          ),
        ],
        _h('Full attendance register'),
        _table(
          ['Roll', 'Name', 'Father Name', 'P', 'A', 'L', '%', 'Absent dates'],
          regRows,
          widths: const {
            0: pw.FixedColumnWidth(30),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(3),
            3: pw.FixedColumnWidth(20),
            4: pw.FixedColumnWidth(20),
            5: pw.FixedColumnWidth(20),
            6: pw.FixedColumnWidth(38),
            7: pw.FlexColumnWidth(2.4),
          },
          colorOf: (r, c) {
            if (c == 4 && regRows[r][4] != '0') return _red;
            return null;
          },
        ),
      ],
    ));
    return Uint8List.fromList(await doc.save());
  }

  // ================== رزلٹ رپورٹ (ایک یا کئی ٹیسٹ) ==================
  static Future<Uint8List> results({
    required String title,
    required String filterLine,
    required List<TestExam> tests,
    required ResultSummary sum,
  }) async {
    final st = Store.instance;
    final doc = pw.Document();
    final ranked = sum.ranked;
    final failed = sum.failed;
    final gc = sum.gradeCount;
    final single = tests.length == 1;

    final testRows = <List<String>>[];
    for (final x in tests) {
      final got = x.marks.values.toList();
      final avg = got.isEmpty ? 0.0 : got.reduce((a, b) => a + b) / got.length;
      final passed = got.where((v) => v >= x.passMark).length;
      testRows.add([
        x.title,
        x.subject == 'ALL' ? 'All' : Subjects.en(x.subject),
        testTypeLabel(x.type, en: true),
        D.prettyEn(D.parse(x.date)),
        f(x.total),
        got.isEmpty ? '-' : f(avg),
        got.isEmpty ? '-' : '${f(passed * 100.0 / got.length)}%',
      ]);
    }

    final rankRows = <List<String>>[
      for (final r in ranked)
        [
          '${r.rank}',
          '${r.s.roll}',
          r.s.name,
          r.s.father,
          f(r.got),
          f(r.max),
          '${f(r.pct)}%',
          r.grade,
          r.pass ? 'Pass' : 'Fail',
        ]
    ];

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: _footer,
      build: (ctx) => [
        _banner(title, '${st.className}  |  $filterLine  |  Generated ${D.prettyEn(DateTime.now())}'),
        pw.SizedBox(height: 10),
        pw.Row(children: [
          _kpi('${sum.testCount}', single ? 'Test' : 'Tests included', _indigo),
          _kpi('${ranked.length}', 'Students appeared', _indigo),
          _kpi('${f(sum.avgPct)}%', 'Class average', _green),
          _kpi('${f(sum.passPct)}%', 'Pass percentage', _green),
          _kpi('${failed.length}', 'Failed', _red),
        ]),
        _h('Tests included'),
        _table(
          ['Title', 'Subject', 'Type', 'Date', 'Total', 'Avg', 'Pass %'],
          testRows,
          widths: const {
            0: pw.FlexColumnWidth(3),
            1: pw.FlexColumnWidth(2.2),
            2: pw.FlexColumnWidth(1.6),
            3: pw.FlexColumnWidth(2),
            4: pw.FixedColumnWidth(34),
            5: pw.FixedColumnWidth(34),
            6: pw.FixedColumnWidth(42),
          },
        ),
        if (ranked.isNotEmpty) ...[
          _h('Toppers'),
          _table(
            ['Position', 'Roll', 'Name', 'Father Name', 'Marks', '%', 'Grade'],
            [
              for (final r in sum.toppers)
                ['${r.rank}', '${r.s.roll}', r.s.name, r.s.father, '${f(r.got)} / ${f(r.max)}', '${f(r.pct)}%', r.grade]
            ],
            widths: const {
              0: pw.FixedColumnWidth(44),
              1: pw.FixedColumnWidth(32),
              2: pw.FlexColumnWidth(3),
              3: pw.FlexColumnWidth(3),
              4: pw.FlexColumnWidth(2),
              5: pw.FixedColumnWidth(42),
              6: pw.FixedColumnWidth(36),
            },
            colorOf: (r, c) => c == 0 ? _green : null,
          ),
          _h('Grade distribution'),
          _table(
            kGrades,
            [
              [for (final g in kGrades) '${gc[g] ?? 0}']
            ],
          ),
        ],
        _h('Failed students (${failed.length})'),
        failed.isEmpty
            ? pw.Text('No failed students.', style: const pw.TextStyle(fontSize: 9))
            : _table(
                ['Roll', 'Name', 'Father Name', 'Marks', '%', 'Failed in'],
                [
                  for (final r in failed)
                    [
                      '${r.s.roll}',
                      r.s.name,
                      r.s.father,
                      '${f(r.got)} / ${f(r.max)}',
                      '${f(r.pct)}%',
                      '${r.fails} test(s)',
                    ]
                ],
                widths: const {
                  0: pw.FixedColumnWidth(32),
                  1: pw.FlexColumnWidth(3),
                  2: pw.FlexColumnWidth(3),
                  3: pw.FlexColumnWidth(2),
                  4: pw.FixedColumnWidth(42),
                  5: pw.FixedColumnWidth(55),
                },
                colorOf: (r, c) => c == 4 ? _red : null,
              ),
        _h('Complete result list'),
        _table(
          ['Pos', 'Roll', 'Name', 'Father Name', 'Obtained', 'Total', '%', 'Grade', 'Result'],
          rankRows,
          widths: const {
            0: pw.FixedColumnWidth(26),
            1: pw.FixedColumnWidth(30),
            2: pw.FlexColumnWidth(3),
            3: pw.FlexColumnWidth(3),
            4: pw.FixedColumnWidth(44),
            5: pw.FixedColumnWidth(34),
            6: pw.FixedColumnWidth(40),
            7: pw.FixedColumnWidth(32),
            8: pw.FixedColumnWidth(36),
          },
          colorOf: (r, c) {
            if (c == 8) return rankRows[r][8] == 'Fail' ? _red : _green;
            return null;
          },
        ),
      ],
    ));
    return Uint8List.fromList(await doc.save());
  }

  // ================== طالب علم کی انفرادی رپورٹ ==================
  static Future<Uint8List> student(Student s) async {
    final st = Store.instance;
    final doc = pw.Document();
    pw.MemoryImage? photo;
    try {
      final bd = await rootBundle.load(s.photo);
      photo = pw.MemoryImage(bd.buffer.asUint8List());
    } catch (_) {
      photo = null;
    }
    final pimg = photo;
    final ov = Analytics.overall(st, s);

    // مہینہ وار
    final monthKeys = <String>{};
    for (final d in st.dates) {
      monthKeys.add(d.substring(0, 7));
    }
    final months = monthKeys.toList()..sort();
    final monthRows = <List<String>>[];
    for (final k in months) {
      final y = int.parse(k.substring(0, 4));
      final mo = int.parse(k.substring(5, 7));
      final ms = Analytics.month(st, y, mo);
      for (final x in ms.stats) {
        if (x.s.id == s.id) {
          monthRows.add(['${D.monthEn(mo)} $y', '${ms.days.length}', '${x.p}', '${x.a}', '${x.l}', '${f(x.pct)}%']);
        }
      }
    }

    // ٹیسٹ
    final testRows = <List<String>>[];
    final myTests = st.tests.where((x) => x.subject == 'ALL' || s.subjects.contains(x.subject)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    for (final x in myTests) {
      final ab = x.absent.contains(s.id);
      final m = x.marks[s.id];
      testRows.add([
        x.title,
        x.subject == 'ALL' ? 'All' : Subjects.en(x.subject),
        D.prettyEn(D.parse(x.date)),
        ab ? 'Absent' : (m == null ? '-' : '${f(m)} / ${f(x.total)}'),
        ab || m == null ? '-' : (m >= x.passMark ? 'Pass' : 'Fail'),
      ]);
    }

    pw.Widget info(String k, String v) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.SizedBox(width: 82, child: pw.Text(k, style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700))),
            pw.Expanded(child: pw.Text(t(v), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
          ]),
        );

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: _footer,
      build: (ctx) => [
        _banner('Student Report', '${st.className}  |  Session ${st.sv('session')}  |  Generated ${D.prettyEn(DateTime.now())}'),
        pw.SizedBox(height: 12),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          if (pimg != null)
            pw.Container(
              width: 80,
              height: 104,
              margin: const pw.EdgeInsets.only(right: 14),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey500, width: 0.6)),
              child: pw.Image(pimg, fit: pw.BoxFit.cover),
            ),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              info('Name', s.name),
              info('Father Name', s.father),
              info('Roll No', '${s.roll}'),
              info('Enrollment No', s.enroll),
              info('B-Form No', s.bform),
              info('Father CNIC', s.cnic),
              info('Group', s.group),
              info('Subjects', s.subjects.join(', ')),
              info('Address', s.address),
              info('Contact', s.phone),
            ]),
          ),
        ]),
        pw.SizedBox(height: 8),
        pw.Row(children: [
          _kpi('${ov.total}', 'Days recorded', _indigo),
          _kpi('${ov.p}', 'Present', _green),
          _kpi('${ov.a}', 'Absent', _red),
          _kpi('${ov.l}', 'Leave', _amber),
          _kpi(ov.total == 0 ? '-' : '${f(ov.pct)}%', 'Attendance', _green),
        ]),
        _h('Month-wise attendance'),
        monthRows.isEmpty
            ? pw.Text('No attendance recorded yet.', style: const pw.TextStyle(fontSize: 9))
            : _table(['Month', 'Working days', 'Present', 'Absent', 'Leave', 'Att. %'], monthRows),
        _h('Tests and results'),
        testRows.isEmpty
            ? pw.Text('No tests recorded yet.', style: const pw.TextStyle(fontSize: 9))
            : _table(
                ['Test', 'Subject', 'Date', 'Marks', 'Result'],
                testRows,
                colorOf: (r, c) {
                  if (c == 4) {
                    if (testRows[r][4] == 'Fail') return _red;
                    if (testRows[r][4] == 'Pass') return _green;
                  }
                  return null;
                },
              ),
      ],
    ));
    return Uint8List.fromList(await doc.save());
  }

  // ================== سبجیکٹ وائز حاضری ==================
  static Future<Uint8List> subjectOverview(int y, int m, List<SubjMonth> list) async {
    final st = Store.instance;
    final doc = pw.Document();
    final rows = <List<String>>[
      for (final x in list)
        [x.subject, Subjects.en(x.subject), '${x.sessions}', '${x.totalP}', '${x.totalA}', '${x.totalL}', '${f(x.avgPct)}%']
    ];
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: _footer,
      build: (ctx) => [
        _banner('Subject-wise Attendance - ${D.monthEn(m)} $y',
            '${st.className}  |  Session ${st.sv('session')}  |  Generated ${D.prettyEn(DateTime.now())}'),
        _h('Subjects summary'),
        _table(
          ['Code', 'Subject', 'Periods held', 'Present', 'Absent', 'Leave', 'Att. %'],
          rows,
          widths: const {
            0: pw.FixedColumnWidth(36),
            1: pw.FlexColumnWidth(3),
            2: pw.FixedColumnWidth(60),
            3: pw.FixedColumnWidth(46),
            4: pw.FixedColumnWidth(46),
            5: pw.FixedColumnWidth(40),
            6: pw.FixedColumnWidth(46),
          },
          colorOf: (r, c) => c == 6 ? (list[r].avgPct >= 75 ? _green : _red) : null,
        ),
      ],
    ));
    return Uint8List.fromList(await doc.save());
  }

  static Future<Uint8List> subjectAttendance(SubjMonth sm) async {
    final st = Store.instance;
    final alert = st.iv('alertPct').toDouble();
    final doc = pw.Document();
    final absent = sm.mostAbsent(10);
    final present = sm.mostPresent(10);
    final low = sm.below(alert);
    final reg = <List<String>>[
      for (final x in sm.stats)
        [
          '${x.s.roll}',
          x.s.name,
          x.s.father,
          '${x.p}',
          '${x.a}',
          '${x.l}',
          x.total == 0 ? '-' : '${f(x.pct)}%',
          x.absent.join(', '),
        ]
    ];
    final w6 = const <int, pw.TableColumnWidth>{
      0: pw.FixedColumnWidth(22),
      1: pw.FixedColumnWidth(32),
      2: pw.FlexColumnWidth(3),
      3: pw.FlexColumnWidth(3),
      4: pw.FixedColumnWidth(40),
      5: pw.FixedColumnWidth(44),
    };
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: _footer,
      build: (ctx) => [
        _banner('Subject Attendance - ${Subjects.en(sm.subject)} - ${D.monthEn(sm.m)} ${sm.y}',
            '${st.className}  |  Session ${st.sv('session')}  |  Generated ${D.prettyEn(DateTime.now())}'),
        pw.SizedBox(height: 10),
        pw.Row(children: [
          _kpi('${sm.sessions}', 'Periods held', _indigo),
          _kpi('${f(sm.avgPct)}%', 'Average attendance', _green),
          _kpi('${sm.totalP}', 'Total present', _green),
          _kpi('${sm.totalA}', 'Total absent', _red),
          _kpi('${sm.totalL}', 'Total leave', _amber),
        ]),
        if (sm.ms.days.isNotEmpty) ...[
          _h('Daily attendance (all periods of the day)'),
          _dailyChart(sm.ms),
        ],
        _h('Most absent students (Top 10)'),
        absent.isEmpty
            ? pw.Text('No absences recorded.', style: const pw.TextStyle(fontSize: 9))
            : _table(
                ['#', 'Roll', 'Name', 'Father Name', 'Absent', 'Att. %'],
                [
                  for (var i = 0; i < absent.length; i++)
                    ['${i + 1}', '${absent[i].s.roll}', absent[i].s.name, absent[i].s.father, '${absent[i].a}', '${f(absent[i].pct)}%']
                ],
                widths: w6,
                colorOf: (r, c) => c == 4 ? _red : null,
              ),
        _h('Most regular students (Top 10)'),
        present.isEmpty
            ? pw.Text('No data.', style: const pw.TextStyle(fontSize: 9))
            : _table(
                ['#', 'Roll', 'Name', 'Father Name', 'Present', 'Att. %'],
                [
                  for (var i = 0; i < present.length; i++)
                    ['${i + 1}', '${present[i].s.roll}', present[i].s.name, present[i].s.father, '${present[i].p}', '${f(present[i].pct)}%']
                ],
                widths: w6,
                colorOf: (r, c) => c == 5 ? _green : null,
              ),
        if (low.isNotEmpty) ...[
          _h('Attendance below ${f(alert)}% (${low.length} students)'),
          _table(
            ['#', 'Roll', 'Name', 'Father Name', 'Absent', 'Att. %'],
            [
              for (var i = 0; i < low.length; i++)
                ['${i + 1}', '${low[i].s.roll}', low[i].s.name, low[i].s.father, '${low[i].a}', '${f(low[i].pct)}%']
            ],
            widths: w6,
            colorOf: (r, c) => c == 5 ? _red : null,
          ),
        ],
        _h('Full register - ${Subjects.en(sm.subject)}'),
        _table(
          ['Roll', 'Name', 'Father Name', 'P', 'A', 'L', '%', 'Absent (day/period)'],
          reg,
          widths: const {
            0: pw.FixedColumnWidth(30),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(3),
            3: pw.FixedColumnWidth(20),
            4: pw.FixedColumnWidth(20),
            5: pw.FixedColumnWidth(20),
            6: pw.FixedColumnWidth(38),
            7: pw.FlexColumnWidth(2.6),
          },
          colorOf: (r, c) => (c == 4 && reg[r][4] != '0') ? _red : null,
        ),
      ],
    ));
    return Uint8List.fromList(await doc.save());
  }
}
