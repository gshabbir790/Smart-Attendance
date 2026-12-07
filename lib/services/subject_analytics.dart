import '../models/exam.dart';
import '../models/student.dart';
import '../utils/dates.dart';
import 'analytics.dart';
import 'store.dart';

class SubjStat {
  final Student s;
  int p = 0;
  int a = 0;
  int l = 0;
  final List<String> absent = []; // مثلاً 5(P2)
  SubjStat(this.s);
  int get total => p + a + l;
  double get pct => total == 0 ? 0 : p * 100.0 / total;
}

class SubjMonth {
  final int y;
  final int m;
  final String subject;
  final MonthSummary ms; // گراف کے لیے (دن وار)
  final List<SubjStat> stats;
  final int sessions; // کتنے پیریڈ لیے گئے
  SubjMonth(this.y, this.m, this.subject, this.ms, this.stats, this.sessions);

  int get totalP => stats.fold(0, (x, e) => x + e.p);
  int get totalA => stats.fold(0, (x, e) => x + e.a);
  int get totalL => stats.fold(0, (x, e) => x + e.l);
  int get total => totalP + totalA + totalL;
  double get avgPct => total == 0 ? 0 : totalP * 100.0 / total;

  List<SubjStat> mostAbsent([int n = 10]) {
    final l = stats.where((e) => e.a > 0).toList();
    l.sort((x, y) {
      final c = y.a.compareTo(x.a);
      return c != 0 ? c : x.s.roll.compareTo(y.s.roll);
    });
    return l.take(n).toList();
  }

  List<SubjStat> mostPresent([int n = 10]) {
    final l = stats.where((e) => e.total > 0).toList();
    l.sort((x, y) {
      var c = y.pct.compareTo(x.pct);
      if (c != 0) return c;
      c = y.p.compareTo(x.p);
      return c != 0 ? c : x.s.roll.compareTo(y.s.roll);
    });
    return l.take(n).toList();
  }

  List<SubjStat> below(double pct) {
    final l = stats.where((e) => e.total > 0 && e.pct < pct).toList();
    l.sort((x, y) => x.pct.compareTo(y.pct));
    return l;
  }
}

class SubjectAnalytics {
  static SubjMonth month(Store st, int y, int m, String subject) {
    final map = <String, SubjStat>{};
    final list = <SubjStat>[];
    for (final s in st.active) {
      if (!s.subjects.contains(subject)) continue;
      final x = SubjStat(s);
      map[s.id] = x;
      list.add(x);
    }
    final keys = st.subjectAtt.keys.where((k) {
      final p = k.split('|');
      return p.length == 3 && p[1] == subject && D.sameMonth(p[0], y, m);
    }).toList()
      ..sort();

    final days = <String>{};
    final dayP = <String, int>{}, dayA = <String, int>{}, dayL = <String, int>{};
    for (final k in keys) {
      final parts = k.split('|');
      final date = parts[0];
      final period = parts[2];
      days.add(date);
      (st.subjectAtt[k] ?? const <String, String>{}).forEach((id, v) {
        final x = map[id];
        if (x == null) return;
        final c = v.split('|').first;
        if (c == 'P') {
          x.p++;
          dayP[date] = (dayP[date] ?? 0) + 1;
        } else if (c == 'A') {
          x.a++;
          dayA[date] = (dayA[date] ?? 0) + 1;
          x.absent.add('${D.parse(date).day}(P$period)');
        } else if (c == 'L') {
          x.l++;
          dayL[date] = (dayL[date] ?? 0) + 1;
        }
      });
    }
    final sorted = days.toList()..sort();
    final ms = MonthSummary(y, m, sorted, <StudentStat>[]);
    ms.dayP.addAll(dayP);
    ms.dayA.addAll(dayA);
    ms.dayL.addAll(dayL);
    return SubjMonth(y, m, subject, ms, list, keys.length);
  }

  /// تمام مضامین کا خلاصہ (جن کے پیریڈ لیے گئے)
  static List<SubjMonth> overview(Store st, int y, int m) {
    final codes = <String>{};
    for (final s in st.active) {
      codes.addAll(s.subjects);
    }
    final ordered = Subjects.order.where(codes.contains).toList()
      ..addAll(codes.where((c) => !Subjects.order.contains(c)));
    final out = <SubjMonth>[];
    for (final c in ordered) {
      final sm = month(st, y, m, c);
      if (sm.sessions > 0) out.add(sm);
    }
    return out;
  }
}
