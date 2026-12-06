import '../models/exam.dart';
import '../models/student.dart';
import '../utils/dates.dart';
import 'analytics.dart';
import 'store.dart';

/// والدین کو بھیجے جانے والے پیغامات (اردو یا انگریزی، سیٹنگز کے مطابق)
class Messages {
  static bool get _ur => false;
  static String get _school => Store.instance.school;
  static String get _cls => Store.instance.className;
  static String get _sign {
    final t = Store.instance.sv('teacher').trim();
    return t.isEmpty ? _school : '$t\n$_school';
  }

  static String _pct(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);

  static String reasonText(String r) {
    if (r.isEmpty) return '';
    const m = {
      'Sick': 'بیماری',
      'Family matter': 'گھریلو مسئلہ',
      'Wedding / function': 'شادی / تقریب',
      'Transport problem': 'سواری کا مسئلہ',
      'Weather': 'موسم',
      'Labour / work': 'مزدوری / کام',
      'Not informed': 'اطلاع نہیں دی',
      'Other': 'دیگر',
    };
    return _ur ? (m[r] ?? r) : r;
  }

  /// آج کی غیر حاضری کی اطلاع
  static String absentToday(Student s, String dateKey) {
    final d = D.parse(dateKey);
    final a = Store.instance.getAtt(dateKey, s.id);
    final leave = a?.s == 'L';
    final reason = reasonText(a?.r ?? '');
    if (_ur) {
      final ds = '${d.day} ${D.monthName(d.month)} ${d.year}';
      return 'السلام علیکم!\n'
          'آپ کا بیٹا ${s.name} ولد ${s.father} (رول نمبر ${s.roll}، $_cls) '
          '$ds کو ${leave ? 'رخصت پر' : 'غیر حاضر'} ہے۔'
          '${reason.isEmpty ? '' : '\nوجہ: $reason'}\n'
          'براہ کرم بچے کی باقاعدہ حاضری یقینی بنائیں۔\n$_sign';
    }
    return 'Assalam o Alaikum!\n'
        'Your son ${s.name} s/o ${s.father} (Roll No ${s.roll}, $_cls) '
        'is ${leave ? 'on leave' : 'absent'} on ${D.prettyEn(d)}.'
        '${reason.isEmpty ? '' : '\nReason: $reason'}\n'
        'Kindly ensure regular attendance.\n$_sign';
  }

  /// ماہانہ حاضری رپورٹ
  static String monthly(StudentStat x, int year, int month) {
    final s = x.s;
    final dates = x.absentDates.map((e) => D.parse(e).day.toString()).join(', ');
    if (_ur) {
      return 'السلام علیکم!\n'
          'طالب علم ${s.name} ولد ${s.father} (رول نمبر ${s.roll}، $_cls) '
          'کی ${D.monthName(month)} $year کی حاضری رپورٹ:\n'
          'حاضر: ${x.p}، غیر حاضر: ${x.a}، رخصت: ${x.l}\n'
          'حاضری: ${_pct(x.pct)}٪\n'
          '${x.a > 0 ? 'غیر حاضری کی تاریخیں: $dates\n' : ''}'
          'براہ کرم بچے کی باقاعدہ حاضری یقینی بنائیں۔\n$_sign';
    }
    return 'Assalam o Alaikum!\n'
        'Attendance report of ${s.name} s/o ${s.father} (Roll No ${s.roll}, $_cls) '
        'for ${D.monthEn(month)} $year:\n'
        'Present: ${x.p}, Absent: ${x.a}, Leave: ${x.l}\n'
        'Attendance: ${_pct(x.pct)}%\n'
        '${x.a > 0 ? 'Absent dates: $dates ${D.monthShortEn(month)}\n' : ''}'
        'Kindly ensure regular attendance.\n$_sign';
  }

  /// ایک ٹیسٹ کا نتیجہ
  static String test(Student s, TestExam t, ResultRow? r) {
    final abs = t.absent.contains(s.id);
    final m = t.marks[s.id];
    final subj = t.subject == 'ALL' ? '' : (_ur ? Subjects.ur(t.subject) : Subjects.en(t.subject));
    final d = D.parse(t.date);
    if (_ur) {
      final res = abs
          ? 'ٹیسٹ میں غیر حاضر'
          : (m == null
              ? 'نمبر ابھی درج نہیں'
              : 'نمبر: ${_pct(m)} / ${_pct(t.total)}'
                  '${m >= t.passMark ? '' : ' (فیل)'}'
                  '${r == null || r.rank == 0 ? '' : '\nپوزیشن: ${r.rank}'}');
      return 'السلام علیکم!\n'
          '${s.name} ولد ${s.father} (رول نمبر ${s.roll}، $_cls) کا '
          '${testTypeLabel(t.type)} ٹیسٹ "${t.title}"${subj.isEmpty ? '' : ' ($subj)'} '
          '(${D.pretty(d)}):\n$res\n$_sign';
    }
    final res = abs
        ? 'Absent in the test'
        : (m == null
            ? 'Marks not entered yet'
            : 'Marks: ${_pct(m)} / ${_pct(t.total)}'
                '${m >= t.passMark ? '' : ' (FAIL)'}'
                '${r == null || r.rank == 0 ? '' : '\nPosition: ${r.rank}'}');
    return 'Assalam o Alaikum!\n'
        '${testTypeLabel(t.type, en: true)} test "${t.title}"${subj.isEmpty ? '' : ' ($subj)'} '
        'result of ${s.name} s/o ${s.father} (Roll No ${s.roll}, $_cls) on ${D.prettyEn(d)}:\n$res\n$_sign';
  }

  /// کئی ٹیسٹوں کا مجموعی نتیجہ
  static String results(ResultRow r, String periodLabel) {
    final s = r.s;
    if (_ur) {
      return 'السلام علیکم!\n'
          '${s.name} ولد ${s.father} (رول نمبر ${s.roll}، $_cls) کا نتیجہ ($periodLabel):\n'
          'کل نمبر: ${_pct(r.got)} / ${_pct(r.max)}\n'
          'فیصد: ${_pct(r.pct)}٪ (گریڈ ${r.grade})\n'
          'کلاس پوزیشن: ${r.rank}\n'
          '${r.pass ? '' : 'بچہ کمزور ہے، براہ کرم توجہ دیں۔\n'}$_sign';
    }
    return 'Assalam o Alaikum!\n'
        'Result of ${s.name} s/o ${s.father} (Roll No ${s.roll}, $_cls) ($periodLabel):\n'
        'Total: ${_pct(r.got)} / ${_pct(r.max)}\n'
        'Percentage: ${_pct(r.pct)}% (Grade ${r.grade})\n'
        'Class position: ${r.rank}\n'
        '${r.pass ? '' : 'The student is weak, kindly pay attention.\n'}$_sign';
  }
}
