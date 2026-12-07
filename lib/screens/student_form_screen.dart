import 'dart:io';
import 'package:excel/excel.dart' hide TextSpan;
import 'package:excel/excel.dart' as xl show TextSpan;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../models/student.dart';
import '../services/store.dart';
import '../widgets/common.dart';

class StudentFormScreen extends StatefulWidget {
  final Student? student;
  const StudentFormScreen({super.key, this.student});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _roll, _name, _father, _enroll, _group, _phone, _subjects;
  String _photoPath = '';
  bool _feePaid = false;
  late final TextEditingController _fee;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _roll = TextEditingController(text: s?.roll.toString() ?? '');
    _name = TextEditingController(text: s?.name ?? '');
    _father = TextEditingController(text: s?.father ?? '');
    _enroll = TextEditingController(text: s?.enroll ?? '');
    _group = TextEditingController(text: s?.group ?? '');
    _phone = TextEditingController(text: s?.phone ?? '');
    _subjects = TextEditingController(text: s?.subjects.join(', ') ?? '');
    _photoPath = s?.photoPath ?? '';
    _feePaid = s?.feePaid ?? false;
    _fee = TextEditingController(text: (s?.feeAmount ?? 0) == 0 ? '' : s!.feeAmount.toString());
  }

  @override
  void dispose() {
    for (final c in [_roll, _name, _father, _enroll, _group, _phone, _subjects, _fee]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
    if (bytes == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final ext = f.extension ?? 'jpg';
    final path = '${dir.path}/student_${DateTime.now().microsecondsSinceEpoch}.$ext';
    await File(path).writeAsBytes(bytes, flush: true);
    if (mounted) setState(() => _photoPath = path);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final st = Store.instance;
    final existing = widget.student;
    final roll = int.parse(_roll.text.trim());
    if (st.students.any((x) => x.roll == roll && x.id != existing?.id)) {
      toast(context, 'This roll number already exists');
      return;
    }
    if (existing == null) {
      st.addStudent(Student(
        id: 'manual_${DateTime.now().microsecondsSinceEpoch}',
        roll: roll, name: _name.text.trim(), father: _father.text.trim(),
        enroll: _enroll.text.trim(), group: _group.text.trim(),
        phone: _phone.text.trim(),
        subjects: _subjects.text.split(',').map((e) => e.trim().toUpperCase()).where((e) => e.isNotEmpty).toList(),
        photoPath: _photoPath, feePaid: _feePaid,
        feeAmount: double.tryParse(_fee.text) ?? 0,
        feeDate: _feePaid ? DateTime.now().toIso8601String().substring(0, 10) : '',
      ));
    } else {
      final index = st.students.indexWhere((x) => x.id == existing.id);
      st.students[index] = Student(
        id: existing.id, roll: roll, name: _name.text.trim(), father: _father.text.trim(),
        enroll: _enroll.text.trim(), group: _group.text.trim(), phone: _phone.text.trim(),
        subjects: _subjects.text.split(',').map((e) => e.trim().toUpperCase()).where((e) => e.isNotEmpty).toList(),
        photoPath: _photoPath, bundledPhoto: existing.bundledPhoto, photoAssetRoll: existing.photoAssetRoll, feePaid: _feePaid,
        feeAmount: double.tryParse(_fee.text) ?? 0,
        feeDate: _feePaid ? (existing.feeDate.isEmpty ? DateTime.now().toIso8601String().substring(0, 10) : existing.feeDate) : '',
        bform: existing.bform, cnic: existing.cnic, address: existing.address,
        admission: existing.admission, noWa: existing.noWa, active: existing.active,
      );
      st.updateStudent();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(context, widget.student == null ? 'Add Student' : 'Edit Student'),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: Column(children: [
            if (_photoPath.isNotEmpty && File(_photoPath).existsSync())
              ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(File(_photoPath), width: 104, height: 126, fit: BoxFit.cover))
            else
              const CircleAvatar(radius: 48, child: Icon(Icons.person, size: 42)),
            TextButton.icon(onPressed: _pickPhoto, icon: const Icon(Icons.add_a_photo), label: const Text('Add / Change Photo')),
          ])),
          TextFormField(controller: _roll, keyboardType: TextInputType.number, decoration: deco(context, 'Roll Number'), validator: (v) => int.tryParse(v ?? '') == null ? 'Enter a valid roll number' : null),
          const SizedBox(height: 10),
          TextFormField(controller: _name, decoration: deco(context, 'Student Name'), validator: (v) => (v ?? '').trim().isEmpty ? 'Name is required' : null),
          const SizedBox(height: 10),
          TextFormField(controller: _father, decoration: deco(context, 'Father Name')),
          const SizedBox(height: 10),
          TextFormField(controller: _enroll, decoration: deco(context, 'Enrollment Number')),
          const SizedBox(height: 10),
          TextFormField(controller: _group, decoration: deco(context, 'Class / Group')),
          const SizedBox(height: 10),
          TextFormField(controller: _subjects, decoration: deco(context, 'Subjects (comma separated)', hint: 'ENG, URD, GEO')),
          const SizedBox(height: 10),
          TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: deco(context, 'Parent Phone')),
          const SizedBox(height: 10),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Fee submitted'), value: _feePaid, onChanged: (v) => setState(() => _feePaid = v)),
          if (_feePaid) TextFormField(controller: _fee, keyboardType: TextInputType.number, decoration: deco(context, 'Fee Amount')),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Save Student')),
        ]),
      ),
    );
  }
}

Future<int> importStudentsFromExcel(BuildContext context) async {
  final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['xlsx'], withData: true);
  if (result == null || result.files.isEmpty || result.files.first.bytes == null) return 0;
  try {
    final workbook = Excel.decodeBytes(result.files.first.bytes!);
    if (workbook.tables.isEmpty) throw Exception('No worksheet');
    final rows = workbook.tables.values.first!.rows;
    if (rows.length < 2) throw Exception('No student rows');
    String spanText(xl.TextSpan span) {
      final ownText = span.text ?? '';
      final childText = (span.children ?? const <xl.TextSpan>[])
          .map(spanText)
          .join();
      return '$ownText$childText';
    }

    String cell(dynamic c) {
      final dynamic value = c?.value;
      if (value is TextCellValue) return spanText(value.value).trim();
      if (value is IntCellValue) return value.value.toString();
      if (value is DoubleCellValue) return value.value.toString();
      if (value is BoolCellValue) return value.value ? 'true' : 'false';
      if (value is FormulaCellValue) return value.formula;
      return value?.toString().trim() ?? '';
    }
    final headers = rows.first.map((c) => cell(c).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')).toList();
    int col(List<String> keys) => headers.indexWhere((h) => keys.contains(h));
    String val(List<dynamic> row, List<String> keys) {
      final i = col(keys);
      return i < 0 || i >= row.length ? '' : cell(row[i]);
    }
    final st = Store.instance;
    var count = 0;
    for (final row in rows.skip(1)) {
      final name = val(row, ['name', 'studentname', 'nameofstudent']);
      final rollText = val(row, ['roll', 'rollno', 'rollnumber', 'srno']);
      final roll = int.tryParse(rollText);
      if (name.isEmpty || roll == null || st.students.any((s) => s.roll == roll)) continue;
      final subj = val(row, ['subjects', 'subject']).split(RegExp(r'[,;/]')).map((e) => e.trim().toUpperCase()).where((e) => e.isNotEmpty).toList();
      st.students.add(Student(
        id: 'excel_${DateTime.now().microsecondsSinceEpoch}_$roll', roll: roll,
        name: name, father: val(row, ['father', 'fathername', 'guardian']),
        enroll: val(row, ['enrollment', 'enrollmentno', 'enroll']),
        group: val(row, ['group', 'class', 'section']),
        phone: val(row, ['phone', 'mobile', 'contact']), subjects: subj,
      ));
      count++;
    }
    st.students.sort((a, b) => a.roll.compareTo(b.roll));
    st.updateStudent();
    return count;
  } catch (e) {
    if (context.mounted) toast(context, 'Could not import Excel file: $e', secs: 5);
    return 0;
  }
}
