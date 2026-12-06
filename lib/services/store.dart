import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../models/student.dart';
import '../utils/dates.dart';

/// تمام ڈیٹا ایک JSON فائل میں (آف لائن)
class Store extends ChangeNotifier {
  static final Store instance = Store._();
  Store._();

  static const _defaults = <String, dynamic>{
    'school': 'Government Higher Secondary School Waryam Wala (Jhang)',
    'className': '11th Class (1st Year)',
    'session': '2026-2028',
    'teacher': '',
    'ur': false,
    'theme': 0, // 0 سسٹم، 1 لائٹ، 2 ڈارک
    'msgUr': true, // والدین کو پیغام اردو میں
    'passPct': 33,
    'alertPct': 75,
  };

  List<Student> students = [];
  final Map<String, Map<String, String>> att = {};
  final Map<String, Map<String, String>> subjectAtt = {};
  List<TestExam> tests = [];
  Map<String, dynamic> settings = Map<String, dynamic>.from(_defaults);

  /// صرف زبان / تھیم بدلنے پر ایپ دوبارہ بنے
  final ValueNotifier<int> ui = ValueNotifier<int>(0);

  File? _file;
  Timer? _timer;

  // ---------- لوڈ / سیو ----------
  Future<void> load() async {
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/smart_attendance.json');
    Map<String, dynamic>? data;
    if (await _file!.exists()) {
      try {
        data = jsonDecode(await _file!.readAsString()) as Map<String, dynamic>;
      } catch (_) {
        data = null;
      }
    }
    if (data == null) {
      await _seed();
    } else {
      _apply(data);
    }
    S.ur = false;
  }

  Future<void> _seed() async {
    final raw = await rootBundle.loadString('assets/students.json');
    final list = jsonDecode(raw) as List;
    students = list.map((e) => Student.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    students.sort((a, b) => a.roll.compareTo(b.roll));
    await _write();
  }

  void _apply(Map<String, dynamic> data) {
    students = ((data['students'] as List?) ?? const [])
        .map((e) => Student.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    students.sort((a, b) => a.roll.compareTo(b.roll));
    att.clear();
    subjectAtt.clear();
    final sa = (data['subjectAtt'] as Map?) ?? const {};
    sa.forEach((key, value) { subjectAtt[key.toString()] = (value as Map).map((k, v) => MapEntry(k.toString(), v.toString())); });
    final a = (data['att'] as Map?) ?? const {};
    a.forEach((date, m) {
      att[date.toString()] = (m as Map).map((k, v) => MapEntry(k.toString(), v.toString()));
    });
    tests = ((data['tests'] as List?) ?? const [])
        .map((e) => TestExam.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    settings = Map<String, dynamic>.from(_defaults);
    final st = data['settings'];
    if (st is Map) {
      st.forEach((k, v) => settings[k.toString()] = v);
    }
    settings['ur'] = false;
    if (settings['school'] == 'GHSS Waryam Wala') {
      settings['school'] = 'Government Higher Secondary School Waryam Wala (Jhang)';
    }
  }

  Map<String, dynamic> toJson() => {
        'v': 2,
        'students': students.map((e) => e.toJson()).toList(),
        'att': att,
        'subjectAtt': subjectAtt,
        'tests': tests.map((e) => e.toJson()).toList(),
        'settings': settings,
      };

  Future<void> _write() async {
    final f = _file;
    if (f == null) return;
    try {
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(toJson()));
      await tmp.rename(f.path);
    } catch (_) {}
  }

  void _changed() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), _write);
    notifyListeners();
  }

  String exportJson() => jsonEncode(toJson());

  Future<bool> importJson(String text) async {
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      if (data['students'] == null) return false;
      _apply(data);
      S.ur = false;
      await _write();
      ui.value++;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> resetAttendanceAndTests() async {
    att.clear();
    subjectAtt.clear();
    tests = [];
    await _write();
    notifyListeners();
  }

  // ---------- سیٹنگز ----------
  String sv(String k) => (settings[k] ?? '').toString();
  bool bv(String k) => settings[k] == true;
  int iv(String k) => (settings[k] is num) ? (settings[k] as num).toInt() : int.tryParse(sv(k)) ?? 0;

  void setSetting(String k, dynamic v) {
    if (k == 'ur') v = false;
    settings[k] = v;
    if (k == 'ur') S.ur = false;
    if (k == 'ur' || k == 'theme') ui.value++;
    _changed();
  }

  String get school => sv('school').isEmpty ? 'School' : sv('school');
  String get className => sv('className');

  // ---------- طلبہ ----------
  List<Student> get active => students.where((s) => s.active).toList();

  Student? byId(String id) {
    for (final s in students) {
      if (s.id == id) return s;
    }
    return null;
  }

  void updateStudent() => _changed();

  // ---------- حاضری ----------
  Att? getAtt(String date, String id) {
    final v = att[date]?[id];
    return v == null ? null : Att.parse(v);
  }

  void setAtt(String date, String id, String s, String reason) {
    att.putIfAbsent(date, () => <String, String>{})[id] = Att(s, reason).encode();
    _changed();
  }

  void clearAtt(String date, String id) {
    final m = att[date];
    if (m == null) return;
    m.remove(id);
    if (m.isEmpty) att.remove(date);
    _changed();
  }

  /// صرف وہ بچے جن کی حاضری ابھی نہیں لگی
  void markAllPresent(String date) {
    final m = att.putIfAbsent(date, () => <String, String>{});
    for (final s in active) {
      m.putIfAbsent(s.id, () => 'P');
    }
    _changed();
  }

  void clearDay(String date) {
    att.remove(date);
    _changed();
  }

  int markedCount(String date) {
    final m = att[date];
    if (m == null) return 0;
    var n = 0;
    for (final s in active) {
      if (m.containsKey(s.id)) n++;
    }
    return n;
  }

  /// حاضری والے تمام دن (ترتیب وار)
  List<String> get dates {
    final l = att.entries.where((e) => e.value.isNotEmpty).map((e) => e.key).toList();
    l.sort();
    return l;
  }

  List<String> datesInMonth(int y, int m) => dates.where((d) => D.sameMonth(d, y, m)).toList();

  // ---------- Subject-wise attendance ----------
  String subjectAttendanceKey(String date, String subject, int period) => '$date|$subject|$period';

  Map<String, String> subjectAttendanceFor(String date, String subject, int period) =>
      subjectAtt[subjectAttendanceKey(date, subject, period)] ?? <String, String>{};

  void setSubjectAtt(String date, String subject, int period, String studentId, String status) {
    final key = subjectAttendanceKey(date, subject, period);
    subjectAtt.putIfAbsent(key, () => <String, String>{})[studentId] = status;
    _changed();
  }

  void clearSubjectAtt(String date, String subject, int period, String studentId) {
    final key = subjectAttendanceKey(date, subject, period);
    subjectAtt[key]?.remove(studentId);
    if (subjectAtt[key]?.isEmpty == true) subjectAtt.remove(key);
    _changed();
  }

  int savedPeriod(String subject) {
    final periods = (settings['subjectPeriods'] as Map?) ?? const {};
    final v = periods[subject];
    return v is num ? v.toInt() : int.tryParse('$v') ?? 1;
  }

  void savePeriod(String subject, int period) {
    final periods = Map<String, dynamic>.from((settings['subjectPeriods'] as Map?) ?? {});
    periods[subject] = period;
    settings['subjectPeriods'] = periods;
    _changed();
  }

  void addStudent(Student student) {
    students.add(student);
    students.sort((a, b) => a.roll.compareTo(b.roll));
    _changed();
  }

  void deleteStudent(String id) {
    students.removeWhere((s) => s.id == id);
    for (final day in att.values) { day.remove(id); }
    for (final day in subjectAtt.values) { day.remove(id); }
    for (final test in tests) { test.marks.remove(id); test.absent.remove(id); }
    _changed();
  }

  // ---------- ٹیسٹ ----------
  void addTest(TestExam t) {
    tests.add(t);
    _changed();
  }

  void testChanged() => _changed();

  void deleteTest(String id) {
    tests.removeWhere((t) => t.id == id);
    _changed();
  }

  TestExam? testById(String id) {
    for (final t in tests) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// اس ٹیسٹ میں شامل ہونے والے طلبہ (مضمون کے مطابق)
  List<Student> eligible(TestExam t) {
    return active.where((s) => t.subject == 'ALL' || s.subjects.contains(t.subject)).toList();
  }
}
