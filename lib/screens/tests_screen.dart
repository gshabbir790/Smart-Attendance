import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/exam.dart';
import '../services/analytics.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import 'marks_screen.dart';
import 'test_detail_screen.dart';

class TestsScreen extends StatefulWidget {
  const TestsScreen({super.key});

  @override
  State<TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends State<TestsScreen> {
  final Store st = Store.instance;
  String _type = 'all';

  Future<void> _new() async {
    final t = await showTestSheet(context);
    if (t == null) return;
    st.addTest(t);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MarksScreen(testId: t.id)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final list = st.tests.where((t) => _type == 'all' || t.type == _type).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        return Scaffold(
          appBar: appBar(context, S.t('Tests & Marks', 'ٹیسٹ اور نمبر'), back: false),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _new,
            icon: const Icon(Icons.add_rounded),
            label: Text(S.t('New test', 'نیا ٹیسٹ')),
          ),
          body: Column(children: [
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final f in ['all', ...kTestTypes])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6, top: 4),
                      child: ChoiceChip(
                        label: Text(f == 'all' ? S.t('All', 'سب') : testTypeLabel(f)),
                        selected: _type == f,
                        onSelected: (_) => setState(() => _type = f),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      Icons.edit_note_rounded,
                      S.t('No tests yet. Tap "New test" to add a daily, weekly or monthly test.',
                          'ابھی کوئی ٹیسٹ نہیں۔ "نیا ٹیسٹ" دبا کر روزانہ، ہفتہ وار یا ماہانہ ٹیسٹ بنائیں۔'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
                      itemCount: list.length,
                      itemBuilder: (context, i) => _card(context, list[i]),
                    ),
            ),
          ]),
        );
      },
    );
  }

  Widget _card(BuildContext context, TestExam t) {
    final el = st.eligible(t);
    final entered = el.where((s) => t.marks.containsKey(s.id) || t.absent.contains(s.id)).length;
    final sum = Results.single(st, t);
    final subj = t.subject == 'ALL' ? S.t('All subjects', 'تمام مضامین') : '${t.subject} - ${S.ur ? Subjects.ur(t.subject) : Subjects.en(t.subject)}';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TestDetailScreen(testId: t.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16), overflow: TextOverflow.ellipsis),
          ),
          Text(D.pretty(D.parse(t.date)), style: TextStyle(fontSize: 12, color: mutedText(context))),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Pill(subj, AppColors.indigo, icon: Icons.menu_book_rounded),
          Pill(testTypeLabel(t.type), AppColors.teal),
          Pill('${S.t('Total', 'کل')} ${t.total.toStringAsFixed(t.total == t.total.roundToDouble() ? 0 : 1)}', AppColors.leave),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${S.t('Marks entered', 'نمبر درج')}: $entered / ${el.length}',
                  style: TextStyle(fontSize: 12, color: mutedText(context))),
              const SizedBox(height: 5),
              PctBar(el.isEmpty ? 0 : entered * 100 / el.length, AppColors.indigo),
            ]),
          ),
          if (sum.ranked.isNotEmpty) ...[
            const SizedBox(width: 14),
            Pill('${S.t('Pass', 'پاس')} ${sum.passPct.toStringAsFixed(0)}%', pctColor(sum.passPct, warn: 60)),
          ],
        ]),
      ]),
    );
  }
}

/// نیا ٹیسٹ بنانے یا ترمیم کی شیٹ
Future<TestExam?> showTestSheet(BuildContext context, {TestExam? existing}) {
  return showModalBottomSheet<TestExam>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _TestForm(existing: existing),
  );
}

class _TestForm extends StatefulWidget {
  final TestExam? existing;
  const _TestForm({this.existing});

  @override
  State<_TestForm> createState() => _TestFormState();
}

class _TestFormState extends State<_TestForm> {
  final Store st = Store.instance;
  late final TextEditingController _title;
  late final TextEditingController _total;
  late final TextEditingController _pass;
  late String _subject;
  late String _type;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _total = TextEditingController(text: e == null ? '20' : e.total.toStringAsFixed(e.total == e.total.roundToDouble() ? 0 : 1));
    _pass = TextEditingController(text: e == null ? '${st.iv('passPct')}' : e.passPct.toStringAsFixed(0));
    _subject = e?.subject ?? 'ALL';
    _type = e?.type ?? 'daily';
    _date = e == null ? D.today() : D.parse(e.date);
  }

  @override
  void dispose() {
    _title.dispose();
    _total.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime(2028, 12, 31),
    );
    if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day));
  }

  void _save() {
    final total = double.tryParse(_total.text.trim().replaceAll(',', '.'));
    final pass = double.tryParse(_pass.text.trim().replaceAll(',', '.')) ?? 33;
    if (total == null || total <= 0) {
      toast(context, S.t('Enter valid total marks', 'کل نمبر درست لکھیں'));
      return;
    }
    var title = _title.text.trim();
    if (title.isEmpty) {
      title = '${_subject == 'ALL' ? 'General' : Subjects.en(_subject)} ${testTypeLabel(_type, en: true)} Test';
    }
    final e = widget.existing;
    if (e != null) {
      e.title = title;
      e.subject = _subject;
      e.type = _type;
      e.date = D.key(_date);
      e.total = total;
      e.passPct = pass;
      Navigator.pop(context, e);
    } else {
      Navigator.pop(
        context,
        TestExam(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: title,
          subject: _subject,
          type: _type,
          date: D.key(_date),
          total: total,
          passPct: pass,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final used = <String>{};
    for (final s in st.active) {
      used.addAll(s.subjects);
    }
    final codes = Subjects.order.where(used.contains).toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(widget.existing == null ? S.t('New test', 'نیا ٹیسٹ') : S.t('Edit test', 'ٹیسٹ میں ترمیم'),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          TextField(controller: _title, decoration: deco(context, S.t('Test title (optional)', 'ٹیسٹ کا عنوان (اختیاری)'), icon: Icons.title_rounded)),
          const SizedBox(height: 14),
          Text(S.t('Subject', 'مضمون'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in ['ALL', ...codes])
              ChoiceChip(
                label: Text(c == 'ALL' ? S.t('All subjects', 'تمام مضامین') : (S.ur ? Subjects.ur(c) : '$c - ${Subjects.en(c)}')),
                selected: _subject == c,
                onSelected: (_) => setState(() => _subject = c),
              ),
          ]),
          const SizedBox(height: 14),
          Text(S.t('Type', 'قسم'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in kTestTypes)
              ChoiceChip(label: Text(testTypeLabel(c)), selected: _type == c, onSelected: (_) => setState(() => _type = c)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _total,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: deco(context, S.t('Total marks', 'کل نمبر'), icon: Icons.numbers_rounded),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _pass,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: deco(context, S.t('Pass %', 'پاس فیصد'), icon: Icons.percent_rounded),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_rounded),
            label: Text(D.full(_date)),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(widget.existing == null ? S.t('Create & enter marks', 'بنائیں اور نمبر لگائیں') : S.t('Save', 'محفوظ کریں')),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
