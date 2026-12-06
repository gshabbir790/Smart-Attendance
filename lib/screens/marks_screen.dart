import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../models/student.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// ٹیسٹ کے نمبر درج کرنا (خودکار محفوظ)
class MarksScreen extends StatefulWidget {
  final String testId;
  const MarksScreen({super.key, required this.testId});

  @override
  State<MarksScreen> createState() => _MarksScreenState();
}

class _MarksScreenState extends State<MarksScreen> {
  final Store st = Store.instance;
  TestExam? _t;
  List<Student> _list = [];
  final Map<String, TextEditingController> _c = {};
  final Set<String> _bad = {};

  String _fmt(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);

  @override
  void initState() {
    super.initState();
    final t = st.testById(widget.testId);
    _t = t;
    if (t != null) {
      _list = st.eligible(t);
      for (final s in _list) {
        final m = t.marks[s.id];
        _c[s.id] = TextEditingController(text: m == null ? '' : _fmt(m));
      }
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed(Student s, String v) {
    final t = _t!;
    final txt = v.trim().replaceAll(',', '.');
    if (txt.isEmpty) {
      t.marks.remove(s.id);
      setState(() => _bad.remove(s.id));
      st.testChanged();
      return;
    }
    final n = double.tryParse(txt);
    if (n == null || n < 0 || n > t.total) {
      setState(() => _bad.add(s.id));
      return;
    }
    t.marks[s.id] = n;
    t.absent.remove(s.id);
    setState(() => _bad.remove(s.id));
    st.testChanged();
  }

  void _toggleAbsent(Student s) {
    final t = _t!;
    setState(() {
      if (t.absent.contains(s.id)) {
        t.absent.remove(s.id);
      } else {
        t.absent.add(s.id);
        t.marks.remove(s.id);
        _c[s.id]!.clear();
        _bad.remove(s.id);
      }
    });
    st.testChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    if (t == null) {
      return Scaffold(appBar: appBar(context, S.t('Marks', 'نمبر')), body: EmptyState(Icons.error_outline, S.t('Test not found', 'ٹیسٹ نہیں ملا')));
    }
    final done = _list.where((s) => t.marks.containsKey(s.id) || t.absent.contains(s.id)).length;
    return Scaffold(
      appBar: appBar(context, t.title),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('${S.t('Total marks', 'کل نمبر')}: ${_fmt(t.total)}   •   ${S.t('Pass', 'پاس')}: ${_fmt(t.passMark)}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Text('$done / ${_list.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 8),
              PctBar(_list.isEmpty ? 0 : done * 100 / _list.length, AppColors.present),
            ]),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            itemCount: _list.length,
            itemBuilder: (context, i) {
              final s = _list[i];
              final abs = t.absent.contains(s.id);
              final bad = _bad.contains(s.id);
              return AppCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  Avatar(s, size: 46),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis),
                      Text('${S.t('Roll', 'رول')} ${s.roll}  •  ${S.t('S/O', 'ولد')} ${s.father}',
                          style: TextStyle(fontSize: 11.5, color: mutedText(context)), overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  SizedBox(
                    width: 74,
                    child: TextField(
                      controller: _c[s.id],
                      enabled: !abs,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      style: TextStyle(fontWeight: FontWeight.w800, color: bad ? AppColors.absent : null),
                      onChanged: (v) => _changed(s, v),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: abs ? S.t('Abs', 'غیر') : '/${_fmt(t.total)}',
                        filled: true,
                        fillColor: bad ? AppColors.absent.withOpacity(0.12) : softFill(context),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _toggleAbsent(s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                      decoration: BoxDecoration(
                        color: abs ? AppColors.absent : AppColors.absent.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(S.t('Abs', 'غیر'),
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: abs ? Colors.white : AppColors.absent)),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}
