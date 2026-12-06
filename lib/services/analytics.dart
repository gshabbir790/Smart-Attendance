import '../models/exam.dart';
import '../models/student.dart';
import 'store.dart';

class StudentStat {
  final Student s;
  int p = 0;
  int a = 0;
  int l = 0;
  final List<String> absentDates = [];
  StudentStat(this.s);
  int get total => p + a + l;
  double get pct => total == 0 ? 0 : p * 100.0 / total;
}

class MonthSummary {
  final int year;
  final int month;
  final List<String> days;
  final Map<String, int> dayP = {};
  final Map<String, int> dayA = {};
  final Map<String, int> dayL = {};
  final List<StudentStat> stats;
  MonthSummary(this.year, this.month, this.days, this.stats);

  int get totalP => stats.fold(0, (x, e) => x + e.p);
  int get totalA => stats.fold(0, (x, e) => x + e.a);
  int get totalL => stats.fold(0, (x, e) => x + e.l);
  int get total => totalP + totalA + totalL;
  double get avgPct => total == 0 ? 0 : totalP * 100.0 / total;

  /// سب سے زیادہ غیر حاضر
  List<StudentStat> mostAbsent([int n = 10]) {
    final l = stats.where((e) => e.a > 0).toList();
    l.sort((x, y) {
      final c = y.a.compareTo(x.a);
      return c != 0 ? c : x.s.roll.compareTo(y.s.roll);
    });
    return l.take(n).toList();
  }

  /// سب سے زیادہ حاضر (فیصد کے مطابق، پھر حاضر دنوں کے مطابق)
  List<StudentStat> mostPresent([int n = 10]) {
    final l = stats.where((e) => e.total > 0).toList();
    l.sort((x, y) {
      var c = y.pct.compareTo(x.pct);
      if (c != 0) return c;
      c = y.p.compareTo(x.p);
      return c != 0 ? c : x.s.roll.compareTo(y.s.roll);
    });
    return l.take(n).toList();
  }

  List<StudentStat> below(double pct) {
    final l = stats.where((e) => e.total > 0 && e.pct < pct).toList();
    l.sort((x, y) => x.pct.compareTo(y.pct));
    return l;
  }
}

class Analytics {
  static MonthSummary month(Store st, int y, int m, {String? group}) {
    final days = st.datesInMonth(y, m);
    final map = <String, StudentStat>{};
    final list = <StudentStat>[];
    for (final s in st.active.where((s) => group == null || group == 'ALL' || s.group == group)) {
      final x = StudentStat(s);
      map[s.id] = x;
      list.add(x);
    }
    final ms = MonthSummary(y, m, days, list);
    for (final d in days) {
      var p = 0, a = 0, l = 0;
      final rec = st.att[d] ?? const <String, String>{};
      rec.forEach((id, v) {
        final x = map[id];
        if (x == null) return;
        final s = v.split('|').first;
        if (s == 'P') {
          x.p++;
          p++;
        } else if (s == 'A') {
          x.a++;
          a++;
          x.absentDates.add(d);
        } else if (s == 'L') {
          x.l++;
          l++;
        }
      });
      ms.dayP[d] = p;
      ms.dayA[d] = a;
      ms.dayL[d] = l;
    }
    return ms;
  }

  /// پورے سیشن کی حاضری ایک طالب علم کی
  static StudentStat overall(Store st, Student s) {
    final x = StudentStat(s);
    for (final d in st.dates) {
      final v = st.att[d]?[s.id];
      if (v == null) continue;
      final c = v.split('|').first;
      if (c == 'P') {
        x.p++;
      } else if (c == 'A') {
        x.a++;
        x.absentDates.add(d);
      } else if (c == 'L') {
        x.l++;
      }
    }
    return x;
  }

  /// مسلسل غیر حاضر دن (تازہ ترین دن سے پیچھے کی طرف)
  static int streakAbsent(Store st, Student s) {
    var n = 0;
    final ds = st.dates.reversed;
    for (final d in ds) {
      final v = st.att[d]?[s.id];
      if (v == null) continue;
      if (v.split('|').first == 'A') {
        n++;
      } else {
        break;
      }
    }
    return n;
  }
}

String gradeOf(double pct) {
  if (pct >= 80) return 'A1';
  if (pct >= 70) return 'A';
  if (pct >= 60) return 'B';
  if (pct >= 50) return 'C';
  if (pct >= 40) return 'D';
  if (pct >= 33) return 'E';
  return 'F';
}

const kGrades = ['A1', 'A', 'B', 'C', 'D', 'E', 'F'];

class ResultRow {
  final Student s;
  double got = 0;
  double max = 0;
  int tests = 0;
  int fails = 0; // کتنے ٹیسٹ میں فیل
  int absents = 0; // کتنے ٹیسٹ میں غیر حاضر
  int rank = 0;
  bool pass = true;
  ResultRow(this.s);
  double get pct => max == 0 ? 0 : got * 100.0 / max;
  String get grade => gradeOf(pct);
}

class ResultSummary {
  final List<ResultRow> rows; // رینک کے مطابق
  final int testCount;
  ResultSummary(this.rows, this.testCount);

  List<ResultRow> get ranked => rows.where((r) => r.tests > 0).toList();
  List<ResultRow> get failed => ranked.where((r) => !r.pass).toList();
  List<ResultRow> get toppers => ranked.take(3).toList();
  double get avgPct => ranked.isEmpty ? 0 : ranked.fold(0.0, (x, r) => x + r.pct) / ranked.length;
  double get passPct => ranked.isEmpty ? 0 : (ranked.length - failed.length) * 100.0 / ranked.length;

  Map<String, int> get gradeCount {
    final m = {for (final g in kGrades) g: 0};
    for (final r in ranked) {
      m[r.grade] = (m[r.grade] ?? 0) + 1;
    }
    return m;
  }
}

class Results {
  static ResultSummary build(Store st, List<TestExam> tests, {double? passPct, String? group}) {
    final pp = passPct ?? st.iv('passPct').toDouble();
    final map = <String, ResultRow>{};
    for (final s in st.active.where((s) => group == null || group == 'ALL' || s.group == group)) {
      map[s.id] = ResultRow(s);
    }
    for (final t in tests) {
      for (final s in st.eligible(t)) {
        final r = map[s.id];
        if (r == null) continue;
        if (t.absent.contains(s.id)) {
          r.absents++;
          continue;
        }
        final m = t.marks[s.id];
        if (m == null) continue;
        r.tests++;
        r.got += m;
        r.max += t.total;
        if (m < t.passMark) r.fails++;
      }
    }
    final rows = map.values.toList();
    for (final r in rows) {
      r.pass = r.tests == 0 ? true : r.pct >= pp;
    }
    rows.sort((a, b) {
      if ((a.tests > 0) != (b.tests > 0)) return a.tests > 0 ? -1 : 1;
      final c = b.pct.compareTo(a.pct);
      return c != 0 ? c : a.s.roll.compareTo(b.s.roll);
    });
    var rank = 0;
    var prevPct = -1.0;
    var shown = 0;
    for (final r in rows) {
      if (r.tests == 0) continue;
      shown++;
      if ((r.pct - prevPct).abs() > 0.0001) {
        rank = shown;
        prevPct = r.pct;
      }
      r.rank = rank;
    }
    return ResultSummary(rows, tests.length);
  }

  /// ایک ٹیسٹ کے رزلٹ
  static ResultSummary single(Store st, TestExam t) => build(st, [t], passPct: t.passPct);
}
