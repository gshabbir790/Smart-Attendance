class Student {
  final String id;
  final int roll;
  String name;
  String father;
  String bform;
  String cnic;
  String enroll;
  String address;
  String group;
  List<String> subjects;
  String admission;
  String phone;
  bool noWa;
  bool active;
  String photoPath;
  bool bundledPhoto;
  int photoAssetRoll;
  bool feePaid;
  double feeAmount;
  String feeDate;

  Student({
    required this.id,
    required this.roll,
    required this.name,
    required this.father,
    this.bform = '',
    this.cnic = '',
    this.enroll = '',
    this.address = '',
    this.group = '',
    this.subjects = const [],
    this.admission = '',
    this.phone = '',
    this.noWa = false,
    this.active = true,
    this.photoPath = '',
    this.bundledPhoto = false,
    this.photoAssetRoll = 0,
    this.feePaid = false,
    this.feeAmount = 0,
    this.feeDate = '',
  });

  String get photo => 'assets/photos/${photoAssetRoll > 0 ? photoAssetRoll : roll}.jpg';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    final a = parts.first[0];
    final b = parts.length > 1 ? parts.last[0] : '';
    return (a + b).toUpperCase();
  }

  String get groupShort {
    switch (group.toUpperCase()) {
      case 'HUMANITIES':
        return 'Humanities';
      case 'GENERAL SCIENCE':
        return 'Gen. Science';
      case 'PRE ENGINEERING':
        return 'Pre-Eng';
      default:
        return group;
    }
  }

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j['id'].toString(),
        roll: (j['roll'] as num).toInt(),
        name: (j['name'] ?? '').toString(),
        father: (j['father'] ?? '').toString(),
        bform: (j['bform'] ?? '').toString(),
        cnic: (j['cnic'] ?? '').toString(),
        enroll: (j['enroll'] ?? '').toString(),
        address: (j['address'] ?? '').toString(),
        group: (j['group'] ?? '').toString(),
        subjects: ((j['subjects'] as List?) ?? const []).map((e) => e.toString()).toList(),
        admission: (j['admission'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        noWa: j['noWa'] == true,
        active: j['active'] != false,
        photoPath: (j['photoPath'] ?? '').toString(),
        bundledPhoto: j['bundledPhoto'] == null ? true : j['bundledPhoto'] == true,
        photoAssetRoll: (j['photoAssetRoll'] as num?)?.toInt() ?? (j['roll'] as num).toInt(),
        feePaid: j['feePaid'] == true,
        feeAmount: (j['feeAmount'] is num) ? (j['feeAmount'] as num).toDouble() : 0,
        feeDate: (j['feeDate'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'roll': roll,
        'name': name,
        'father': father,
        'bform': bform,
        'cnic': cnic,
        'enroll': enroll,
        'address': address,
        'group': group,
        'subjects': subjects,
        'admission': admission,
        'phone': phone,
        'noWa': noWa,
        'active': active,
        'photoPath': photoPath,
        'bundledPhoto': bundledPhoto,
        'photoAssetRoll': photoAssetRoll,
        'feePaid': feePaid,
        'feeAmount': feeAmount,
        'feeDate': feeDate,
      };
}

/// ایک دن کی حاضری: s = P / A / L ، r = وجہ
class Att {
  final String s;
  final String r;
  const Att(this.s, this.r);

  static Att parse(String v) {
    final i = v.indexOf('|');
    if (i < 0) return Att(v, '');
    return Att(v.substring(0, i), v.substring(i + 1));
  }

  String encode() => r.isEmpty ? s : '$s|$r';
}
