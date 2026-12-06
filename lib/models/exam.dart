import '../l10n/strings.dart';

class Subjects {
  static const names = {
    'URD': ['Urdu', 'اردو'],
    'ENG': ['English', 'انگریزی'],
    'IED': ['Islamic Education', 'اسلامی تعلیم'],
    'THQ': ['Tarjuma-tul-Quran', 'ترجمہ القرآن'],
    'CIV': ['Civics', 'شہریت'],
    'GEO': ['Geography', 'جغرافیہ'],
    'HPE': ['Health & Phys. Edu', 'صحت و جسمانی تعلیم'],
    'EDU': ['Education', 'تعلیم'],
    'ARB': ['Arabic', 'عربی'],
    'CSC': ['Computer Science', 'کمپیوٹر سائنس'],
    'MTH': ['Mathematics', 'ریاضی'],
    'PHY': ['Physics', 'طبیعیات'],
    'CHM': ['Chemistry', 'کیمیا'],
  };

  static const order = ['URD', 'ENG', 'IED', 'THQ', 'CIV', 'GEO', 'HPE', 'EDU', 'ARB', 'CSC', 'MTH', 'PHY', 'CHM'];

  static String en(String code) => code == 'ALL' ? 'All Subjects' : (names[code]?[0] ?? code);
  static String ur(String code) => code == 'ALL' ? 'تمام مضامین' : (names[code]?[1] ?? code);
}

class TestExam {
  final String id;
  String title;
  String subject; // مضمون کا کوڈ یا ALL
  String type; // daily / weekly / monthly / term
  String date; // yyyy-MM-dd
  double total;
  double passPct;
  final Map<String, double> marks;
  final Set<String> absent;

  TestExam({
    required this.id,
    required this.title,
    required this.subject,
    required this.type,
    required this.date,
    required this.total,
    required this.passPct,
    Map<String, double>? marks,
    Set<String>? absent,
  })  : marks = marks ?? {},
        absent = absent ?? {};

  double get passMark => total * passPct / 100.0;

  factory TestExam.fromJson(Map<String, dynamic> j) => TestExam(
        id: j['id'].toString(),
        title: (j['title'] ?? '').toString(),
        subject: (j['subject'] ?? 'ALL').toString(),
        type: (j['type'] ?? 'daily').toString(),
        date: (j['date'] ?? '').toString(),
        total: (j['total'] as num).toDouble(),
        passPct: ((j['passPct'] ?? 33) as num).toDouble(),
        marks: ((j['marks'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
        absent: ((j['absent'] as List?) ?? const []).map((e) => e.toString()).toSet(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'type': type,
        'date': date,
        'total': total,
        'passPct': passPct,
        'marks': marks,
        'absent': absent.toList(),
      };
}

const kTestTypes = ['daily', 'weekly', 'monthly', 'term'];

String testTypeLabel(String t, {bool en = false}) {
  const e = {'daily': 'Daily', 'weekly': 'Weekly', 'monthly': 'Monthly', 'term': 'Term / Exam'};
  const u = {'daily': 'روزانہ', 'weekly': 'ہفتہ وار', 'monthly': 'ماہانہ', 'term': 'امتحان'};
  return en ? (e[t] ?? t) : ((S.ur ? u[t] : e[t]) ?? t);
}
