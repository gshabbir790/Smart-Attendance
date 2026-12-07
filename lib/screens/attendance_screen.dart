import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/student.dart';
import '../services/messages.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import 'send_screen.dart';
import 'subject_attendance_screen.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final Store st = Store.instance;
  DateTime _date = D.today();
  bool _cardMode = true;
  String _filter = 'all'; // all, todo, P, A, L (صرف لسٹ موڈ)
  String _group = 'ALL';
  int _index = 0;
  PageController _pc = PageController();

  String get _key => D.key(_date);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  List<Student> _students() {
    return st.active.where((s) => _group == 'ALL' || s.group.toUpperCase() == _group).toList();
  }

  void _setDate(DateTime d) {
    setState(() {
      _date = d;
      _index = 0;
    });
    if (_pc.hasClients) _pc.jumpToPage(0);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2026, 1, 1),
      lastDate: D.today(),
    );
    if (d != null) _setDate(DateTime(d.year, d.month, d.day));
  }

  /// حاضری لگائیں؛ کامیاب ہو تو true
  Future<bool> _mark(Student s, String code) async {
    final cur = st.getAtt(_key, s.id);
    if (code == 'P') {
      if (cur?.s == 'P') {
        st.clearAtt(_key, s.id);
        return false;
      }
      st.setAtt(_key, s.id, 'P', '');
      return true;
    }
    final r = await pickReason(context, current: cur?.s == code ? cur!.r : '', leave: code == 'L');
    if (r == null) return false;
    st.setAtt(_key, s.id, code, r);
    return true;
  }

  Future<void> _markAndNext(Student s, String code, int total) async {
    final ok = await _mark(s, code);
    if (ok && mounted && _index < total - 1) {
      _pc.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    }
  }

  void _jumpToPending(List<Student> list) {
    final i = list.indexWhere((s) => st.getAtt(_key, s.id) == null);
    if (i < 0) {
      toast(context, S.t('All students are marked', 'تمام طلبہ کی حاضری لگ چکی ہے'));
      return;
    }
    if (_cardMode && _pc.hasClients) {
      _pc.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  Future<void> _menu(String v, List<Student> absent) async {
    if (v == 'all') {
      final ok = await confirm(
        context,
        S.t('Mark all present?', 'سب کو حاضر کریں؟'),
        S.t('Only students not yet marked will be set to Present.', 'صرف وہ طلبہ حاضر ہوں گے جن کی حاضری ابھی نہیں لگی۔'),
        ok: S.t('Yes', 'جی ہاں'),
      );
      if (ok) st.markAllPresent(_key);
    } else if (v == 'clear') {
      final ok = await confirm(
        context,
        S.t('Clear this day?', 'اس دن کی حاضری مٹائیں؟'),
        S.t('All attendance of this date will be removed.', 'اس تاریخ کی تمام حاضری ختم ہو جائے گی۔'),
        ok: S.t('Clear', 'مٹائیں'),
      );
      if (ok) st.clearDay(_key);
    } else if (v == 'notify') {
      if (absent.isEmpty) {
        toast(context, S.t('No absent students on this day', 'اس دن کوئی غیر حاضر نہیں'));
        return;
      }
      if (!mounted) return;
      final key = _key;
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SendScreen(
            title: S.t('Notify absentees', 'غیر حاضر طلبہ کے والدین کو اطلاع'),
            students: absent,
            message: (s) => Messages.absentToday(s, key),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final list = _students();
        var p = 0, a = 0, l = 0;
        final absent = <Student>[];
        for (final s in list) {
          final x = st.getAtt(_key, s.id);
          if (x == null) continue;
          if (x.s == 'P') {
            p++;
          } else if (x.s == 'A') {
            a++;
            absent.add(s);
          } else {
            l++;
          }
        }
        final marked = p + a + l;
        return Scaffold(
          appBar: appBar(
            context,
            S.t('Attendance', 'حاضری'),
            back: false,
            actions: [
              IconButton(
                tooltip: 'Subject attendance',
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SubjectAttendanceScreen())),
                icon: const Icon(Icons.menu_book_rounded),
              ),
              IconButton(
                tooltip: S.t('Next pending', 'اگلا باقی'),
                onPressed: () => _jumpToPending(list),
                icon: const Icon(Icons.skip_next_rounded),
              ),
              PopupMenuButton<String>(
                onSelected: (v) => _menu(v, absent),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'all', child: Text(S.t('Mark all present', 'سب کو حاضر کریں'))),
                  PopupMenuItem(value: 'notify', child: Text(S.t('Notify absentees', 'غیر حاضر کے والدین کو اطلاع'))),
                  PopupMenuItem(value: 'clear', child: Text(S.t('Clear this day', 'اس دن کی حاضری مٹائیں'))),
                ],
              ),
            ],
          ),
          body: Column(children: [
            _dateBar(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const SubjectAttendanceScreen()),
                  ),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(S.t('Subject-wise attendance (period / subject)', 'سبجیکٹ وائز حاضری (پیریڈ / مضمون)')),
                ),
              ),
            ),
            _summary(context, p, a, l, list.length, marked),
            _controls(context),
            Expanded(child: _cardMode ? _cards(context, list) : _listView(context, list)),
          ]),
        );
      },
    );
  }

  Widget _dateBar(BuildContext context) {
    final isToday = D.key(_date) == D.key(D.today());
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(children: [
          IconButton(
            onPressed: () => _setDate(_date.subtract(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.indigo),
                    const SizedBox(width: 8),
                    Text(D.full(_date), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ]),
                  if (_date.weekday == DateTime.sunday)
                    Text(S.t('Sunday (holiday?)', 'اتوار (چھٹی؟)'),
                        style: const TextStyle(fontSize: 11, color: AppColors.leave, fontWeight: FontWeight.w700))
                  else if (isToday)
                    Text(S.t('Today', 'آج'), style: TextStyle(fontSize: 11, color: mutedText(context))),
                ]),
              ),
            ),
          ),
          IconButton(
            onPressed: isToday ? null : () => _setDate(_date.add(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ]),
      ),
    );
  }

  Widget _summary(BuildContext context, int p, int a, int l, int total, int marked) {
    Widget chip(String label, int n, Color c) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(color: c.withOpacity(0.13), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text('$n', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: c)),
              Text(label, style: TextStyle(fontSize: 11, color: c)),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 6, 9, 0),
      child: Column(children: [
        Row(children: [
          chip(S.t('Present', 'حاضر'), p, AppColors.present),
          chip(S.t('Absent', 'غیر حاضر'), a, AppColors.absent),
          chip(S.t('Leave', 'رخصت'), l, AppColors.leave),
          chip(S.t('Pending', 'باقی'), total - marked, Colors.blueGrey),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 8, 3, 0),
          child: PctBar(total == 0 ? 0 : marked * 100 / total, AppColors.indigo, height: 6),
        ),
      ]),
    );
  }

  Widget _controls(BuildContext context) {
    final groups = <String>{};
    for (final s in st.active) {
      groups.add(s.group.toUpperCase());
    }
    final gl = groups.toList()..sort();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<bool>(value: true, icon: const Icon(Icons.style_rounded, size: 18), label: Text(S.t('Cards', 'کارڈ'))),
                ButtonSegment<bool>(value: false, icon: const Icon(Icons.view_list_rounded, size: 18), label: Text(S.t('List', 'فہرست'))),
              ],
              selected: {_cardMode},
              onSelectionChanged: (v) => setState(() => _cardMode = v.first),
            ),
          ),
        ]),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            if (!_cardMode) ...[
              for (final f in const ['all', 'todo', 'P', 'A', 'L'])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6, top: 6),
                  child: ChoiceChip(
                    label: Text(f == 'all'
                        ? S.t('All', 'سب')
                        : (f == 'todo' ? S.t('Pending', 'باقی') : statusLabel(f))),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
              const SizedBox(width: 6),
            ],
            if (gl.length > 1)
              for (final g in ['ALL', ...gl])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6, top: 6),
                  child: ChoiceChip(
                    label: Text(g == 'ALL' ? S.t('All groups', 'تمام گروپ') : _groupName(g)),
                    selected: _group == g,
                    onSelected: (_) => setState(() {
                      _group = g;
                      _index = 0;
                      if (_pc.hasClients) _pc.jumpToPage(0);
                    }),
                  ),
                ),
          ]),
        ),
      ]),
    );
  }

  String _groupName(String g) {
    switch (g) {
      case 'HUMANITIES':
        return S.t('Humanities', 'ہیومینٹیز');
      case 'GENERAL SCIENCE':
        return S.t('Gen. Science', 'جنرل سائنس');
      case 'PRE ENGINEERING':
        return S.t('Pre-Eng', 'پری انجینئرنگ');
      default:
        return g;
    }
  }

  // ---------- کارڈ موڈ ----------
  Widget _cards(BuildContext context, List<Student> list) {
    if (list.isEmpty) return EmptyState(Icons.groups_outlined, S.t('No students', 'کوئی طالب علم نہیں'));
    if (_index >= list.length) _index = list.length - 1;
    return Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _pc,
          itemCount: list.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) => _studentCard(context, list[i], list.length),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Row(children: [
          IconButton.filledTonal(
            onPressed: _index > 0
                ? () => _pc.previousPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
                : null,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          Expanded(
            child: Center(
              child: InkWell(
                onTap: () => _jumpDialog(list),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text('${_index + 1} / ${list.length}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
            ),
          ),
          IconButton.filledTonal(
            onPressed: _index < list.length - 1
                ? () => _pc.nextPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
                : null,
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
          ),
        ]),
      ),
    ]);
  }

  Future<void> _jumpDialog(List<Student> list) async {
    final v = await askText(context, S.t('Go to roll no', 'رول نمبر پر جائیں'), '', type: TextInputType.number);
    if (v == null || v.isEmpty) return;
    final n = int.tryParse(v);
    final i = list.indexWhere((s) => s.roll == n);
    if (i >= 0 && _pc.hasClients) {
      _pc.jumpToPage(i);
    } else if (mounted) {
      toast(context, S.t('Roll no not found', 'رول نمبر نہیں ملا'));
    }
  }

  Widget _studentCard(BuildContext context, Student s, int total) {
    final cur = st.getAtt(_key, s.id);
    final code = cur?.s ?? '';
    Widget action(String label, String value, IconData icon) {
      final c = statusColor(value);
      final selected = code == value;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
              foregroundColor: selected ? Colors.white : c,
              backgroundColor: selected ? c : c.withOpacity(.08),
              side: BorderSide(color: c, width: selected ? 0 : 1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => _markAndNext(s, value, total),
            icon: Icon(icon, size: 17),
            label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 8),
      children: [
        AppCard(
          padding: const EdgeInsets.all(12),
          radius: 20,
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              GestureDetector(
                onTap: () => showPhoto(context, s),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: code.isEmpty ? softFill(context) : statusColor(code), width: 3),
                  ),
                  child: Avatar(s, size: 104, circle: false),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 112,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  action('Present', 'P', Icons.check_circle_rounded),
                  action('Absent', 'A', Icons.cancel_rounded),
                  action('Leave', 'L', Icons.event_busy_rounded),
                ]),
              ),
            ]),
            const SizedBox(height: 9),
            Text(s.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('S/O ${s.father}', textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: mutedText(context))),
            const SizedBox(height: 5),
            Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 5, children: [
              Pill('Roll ${s.roll}', AppColors.indigo),
              if (s.enroll.isNotEmpty) Pill('Enroll ${s.enroll}', AppColors.teal),
              Pill(s.groupShort, AppColors.leave),
              if (code.isNotEmpty) Pill(statusLabel(code), statusColor(code)),
            ]),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(spacing: 5, runSpacing: 4, children: [
                for (final subject in s.subjects.take(6))
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: softFill(context), borderRadius: BorderRadius.circular(7)),
                    child: Text(subject, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
            if ((code == 'A' || code == 'L') && (cur?.r ?? '').isNotEmpty) ...[
              const SizedBox(height: 7),
              Align(alignment: Alignment.centerLeft,
                child: Text('${code == 'L' ? 'Leave' : 'Absence'}: ${reasonLabel(cur!.r)}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: statusColor(code), fontWeight: FontWeight.w700))),
            ],
          ]),
        ),
      ],
    );
  }

  // ---------- لسٹ موڈ ----------
  Widget _listView(BuildContext context, List<Student> all) {
    final list = all.where((s) {
      final x = st.getAtt(_key, s.id);
      switch (_filter) {
        case 'todo':
          return x == null;
        case 'P':
        case 'A':
        case 'L':
          return x?.s == _filter;
        default:
          return true;
      }
    }).toList();
    if (list.isEmpty) return EmptyState(Icons.search_off_rounded, S.t('Nothing to show', 'کچھ نہیں ملا'));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final s = list[i];
        final cur = st.getAtt(_key, s.id);
        final code = cur?.s ?? '';
        return AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            GestureDetector(onTap: () => showPhoto(context, s), child: Avatar(s, size: 52)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14), overflow: TextOverflow.ellipsis),
                Text('${S.t('S/O', 'ولد')} ${s.father}',
                    style: TextStyle(fontSize: 12, color: mutedText(context)), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Row(children: [
                  Text('${S.t('Roll', 'رول')} ${s.roll}',
                      style: TextStyle(fontSize: 11.5, color: mutedText(context), fontWeight: FontWeight.w700)),
                  if ((code == 'A' || code == 'L') && (cur?.r ?? '').isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(child: Pill(reasonLabel(cur!.r), statusColor(code))),
                  ],
                ]),
              ]),
            ),
            _miniBtn('P', code, () => _mark(s, 'P')),
            const SizedBox(width: 6),
            _miniBtn('A', code, () => _mark(s, 'A')),
            const SizedBox(width: 6),
            _miniBtn('L', code, () => _mark(s, 'L')),
          ]),
        );
      },
    );
  }

  Widget _miniBtn(String code, String current, VoidCallback onTap) {
    final c = statusColor(code);
    final sel = current == code;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: sel ? c : c.withOpacity(0.12),
          border: Border.all(color: c, width: sel ? 0 : 1.2),
        ),
        child: Text(code, style: TextStyle(color: sel ? Colors.white : c, fontWeight: FontWeight.w800)),
      ),
    );
  }
}
