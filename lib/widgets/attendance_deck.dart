import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/student.dart';
import '../screens/subject_attendance_screen.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'common.dart';

/// اوپر کا سوئچ: روزانہ حاضری | سبجیکٹ وائز
class AttModeSwitch extends StatelessWidget {
  final bool subject;
  const AttModeSwitch({super.key, required this.subject});

  Widget _seg(BuildContext c, IconData icon, String label, bool selected, VoidCallback? onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.indigo : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: selected ? Colors.white : mutedText(c)),
            const SizedBox(width: 7),
            Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : mutedText(c))),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: softFill(context), borderRadius: BorderRadius.circular(17)),
        child: Row(children: [
          _seg(context, Icons.fact_check_rounded, S.t('Daily', 'روزانہ حاضری'), !subject,
              subject ? () => Navigator.pop(context) : null),
          _seg(
            context,
            Icons.menu_book_rounded,
            S.t('Subject-wise', 'سبجیکٹ وائز'),
            subject,
            subject
                ? null
                : () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SubjectAttendanceScreen())),
          ),
        ]),
      ),
    );
  }
}

/// تاریخ کی پٹی
class AttDateBar extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  const AttDateBar({super.key, required this.date, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isToday = D.key(date) == D.key(D.today());
    return Container(
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDark(context)
            ? const []
            : const [BoxShadow(color: Color(0x120F1F3D), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(date.subtract(const Duration(days: 1))),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(2026, 1, 1),
                lastDate: D.today(),
              );
              if (d != null) onChanged(DateTime(d.year, d.month, d.day));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.calendar_month_rounded, size: 16, color: AppColors.indigo),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(D.full(date),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ),
                ]),
                if (date.weekday == DateTime.sunday)
                  Text(S.t('Sunday (holiday?)', 'اتوار (چھٹی؟)'),
                      style: const TextStyle(fontSize: 10.5, color: AppColors.leave, fontWeight: FontWeight.w700))
                else if (isToday)
                  Text(S.t('Today', 'آج'), style: TextStyle(fontSize: 10.5, color: mutedText(context))),
              ]),
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: isToday ? null : () => onChanged(date.add(const Duration(days: 1))),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ]),
    );
  }
}

/// حاضر / غیر حاضر / رخصت / باقی کی چھوٹی پٹی
class AttStats extends StatelessWidget {
  final int p, a, l, total;
  const AttStats({super.key, required this.p, required this.a, required this.l, required this.total});

  Widget _chip(String label, int n, Color c) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(color: c.withOpacity(0.13), borderRadius: BorderRadius.circular(12)),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            Text('$n', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: c)),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final marked = p + a + l;
    return Column(children: [
      Row(children: [
        _chip(S.t('Present', 'حاضر'), p, AppColors.present),
        _chip(S.t('Absent', 'غیر حاضر'), a, AppColors.absent),
        _chip(S.t('Leave', 'رخصت'), l, AppColors.leave),
        _chip(S.t('Pending', 'باقی'), total - marked, Colors.blueGrey),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(3, 7, 3, 0),
        child: PctBar(total == 0 ? 0 : marked * 100 / total, AppColors.indigo, height: 5),
      ),
    ]);
  }
}

/// کارڈ / فہرست والا مشترکہ حاضری ڈیک (روزانہ اور سبجیکٹ وائز دونوں کے لیے)
class AttendanceDeck extends StatefulWidget {
  final List<Student> students;
  final Att? Function(Student) statusOf;
  final void Function(Student s, String code, String reason) onMark;
  final void Function(Student s) onClear;
  final String resetKey;
  final String? highlightSubject;
  const AttendanceDeck({
    super.key,
    required this.students,
    required this.statusOf,
    required this.onMark,
    required this.onClear,
    required this.resetKey,
    this.highlightSubject,
  });

  @override
  State<AttendanceDeck> createState() => _AttendanceDeckState();
}

class _AttendanceDeckState extends State<AttendanceDeck> {
  bool _cards = true;
  String _filter = 'all';
  String _group = 'ALL';
  int _index = 0;
  PageController _pc = PageController();

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AttendanceDeck old) {
    super.didUpdateWidget(old);
    if (old.resetKey != widget.resetKey) _resetPage();
  }

  void _resetPage() {
    _index = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pc.hasClients) _pc.jumpToPage(0);
    });
  }

  List<Student> get _base =>
      widget.students.where((s) => _group == 'ALL' || s.group.toUpperCase() == _group).toList();

  /// P / A فوراً، L پر وجہ پوچھی جاتی ہے۔ کامیاب ہو تو true
  Future<bool> _mark(Student s, String code) async {
    if (code == 'L') {
      final cur = widget.statusOf(s);
      final r = await pickReason(context, current: cur?.s == 'L' ? cur!.r : '', leave: true);
      if (r == null) return false;
      widget.onMark(s, 'L', r);
      return true;
    }
    widget.onMark(s, code, '');
    return true;
  }

  Future<void> _markAndNext(Student s, String code, int total) async {
    final ok = await _mark(s, code);
    if (ok && mounted && _index < total - 1 && _pc.hasClients) {
      _pc.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    }
  }

  void _jumpPending(List<Student> base) {
    if (base.isEmpty) return;
    for (var k = 1; k <= base.length; k++) {
      final i = (_index + k) % base.length;
      if (widget.statusOf(base[i]) == null) {
        if (_pc.hasClients) _pc.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        return;
      }
    }
    toast(context, S.t('All students are marked', 'تمام طلبہ کی حاضری لگ چکی ہے'));
  }

  Future<void> _jumpRoll(List<Student> base) async {
    final v = await askText(context, S.t('Go to roll no', 'رول نمبر پر جائیں'), '', type: TextInputType.number);
    if (v == null || v.isEmpty) return;
    final i = base.indexWhere((s) => s.roll == int.tryParse(v));
    if (i >= 0 && _pc.hasClients) {
      _pc.jumpToPage(i);
    } else if (mounted) {
      toast(context, S.t('Roll no not found', 'رول نمبر نہیں ملا'));
    }
  }

  String _gName(String g) {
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

  @override
  Widget build(BuildContext context) {
    final base = _base;
    if (_index >= base.length) _index = base.isEmpty ? 0 : base.length - 1;
    final groups = <String>{for (final s in widget.students) s.group.toUpperCase()}.toList()..sort();
    return Column(children: [
      _toolbar(groups),
      Expanded(child: _cards ? _cardsView(base) : _listView(base)),
    ]);
  }

  Widget _tog(IconData icon, bool cards) {
    final sel = _cards == cards;
    return GestureDetector(
      onTap: () {
        if (_cards == cards) return;
        setState(() {
          _cards = cards;
          if (cards) {
            _pc.dispose();
            _pc = PageController(initialPage: _index);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? AppColors.indigo : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 20, color: sel ? Colors.white : mutedText(context)),
      ),
    );
  }

  Widget _toolbar(List<String> groups) {
    return SizedBox(
      height: 50,
      child: Row(children: [
        const SizedBox(width: 14),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: softFill(context), borderRadius: BorderRadius.circular(14)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _tog(Icons.style_rounded, true),
            _tog(Icons.view_list_rounded, false),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ListView(scrollDirection: Axis.horizontal, children: [
            if (!_cards)
              for (final f in const ['all', 'todo', 'P', 'A', 'L'])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Center(
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(f == 'all' ? S.t('All', 'سب') : (f == 'todo' ? S.t('Pending', 'باقی') : statusLabel(f))),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
                ),
            if (groups.length > 1)
              for (final g in ['ALL', ...groups])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Center(
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(g == 'ALL' ? S.t('All groups', 'تمام گروپ') : _gName(g)),
                      selected: _group == g,
                      onSelected: (_) => setState(() {
                        _group = g;
                        _resetPage();
                      }),
                    ),
                  ),
                ),
          ]),
        ),
      ]),
    );
  }

  // ---------------- کارڈ موڈ ----------------
  Widget _cardsView(List<Student> base) {
    if (base.isEmpty) return EmptyState(Icons.groups_outlined, S.t('No students', 'کوئی طالب علم نہیں'));
    return Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _pc,
          itemCount: base.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) => _card(base[i]),
        ),
      ),
      _panel(base),
    ]);
  }

  Widget _card(Student s) {
    final cur = widget.statusOf(s);
    final code = cur?.s ?? '';
    final col = code.isEmpty ? Colors.blueGrey : statusColor(code);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      children: [
        AppCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(children: [
            Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
              GestureDetector(
                onTap: () => showPhoto(context, s),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: code.isEmpty ? softFill(context) : col,
                    borderRadius: BorderRadius.circular(27),
                  ),
                  child: Avatar(s, size: 126, circle: false),
                ),
              ),
              Positioned(
                bottom: -13,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  decoration: BoxDecoration(
                    color: col,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: col.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: Text(statusLabel(code),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ),
            ]),
            const SizedBox(height: 24),
            Text(s.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('${S.t('S/O', 'ولد')} ${s.father}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: mutedText(context))),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
              Pill('${S.t('Roll', 'رول')} ${s.roll}', AppColors.indigo, icon: Icons.tag_rounded),
              if (s.enroll.isNotEmpty) Pill('${S.t('Enroll', 'انرولمنٹ')} ${s.enroll}', AppColors.teal, icon: Icons.badge_outlined),
              Pill(s.groupShort, AppColors.leave),
            ]),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 5, runSpacing: 5, children: [
              for (final c in s.subjects)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c == widget.highlightSubject ? AppColors.indigo : softFill(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(c,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c == widget.highlightSubject ? Colors.white : null)),
                ),
            ]),
            if (code == 'L' && (cur?.r ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Pill('${S.t('Reason', 'وجہ')}: ${reasonLabel(cur!.r)}', AppColors.leave, icon: Icons.notes_rounded),
            ],
            if (code.isNotEmpty)
              TextButton(
                onPressed: () => widget.onClear(s),
                child: Text(S.t('Clear mark', 'نشان ہٹائیں'), style: const TextStyle(fontSize: 12)),
              ),
          ]),
        ),
      ],
    );
  }

  Widget _big(IconData icon, String label, String code, String cur, VoidCallback onTap) {
    final c = statusColor(code);
    final sel = cur == code;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: sel ? c : c.withOpacity(0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c, width: sel ? 0 : 1.3),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: sel ? Colors.white : c, size: 26),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(color: sel ? Colors.white : c, fontWeight: FontWeight.w800, fontSize: 12.5)),
          ]),
        ),
      ),
    );
  }

  Widget _panel(List<Student> base) {
    final i = _index.clamp(0, base.length - 1);
    final s = base[i];
    final code = widget.statusOf(s)?.s ?? '';
    final n = base.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: isDark(context)
            ? const []
            : const [BoxShadow(color: Color(0x1A0F1F3D), blurRadius: 16, offset: Offset(0, -4))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          _big(Icons.check_circle_rounded, S.t('Present', 'حاضر'), 'P', code, () => _markAndNext(s, 'P', n)),
          const SizedBox(width: 8),
          _big(Icons.cancel_rounded, S.t('Absent', 'غیر حاضر'), 'A', code, () => _markAndNext(s, 'A', n)),
          const SizedBox(width: 8),
          _big(Icons.event_busy_rounded, S.t('Leave', 'رخصت'), 'L', code, () => _markAndNext(s, 'L', n)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: i > 0
                ? () => _pc.previousPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
                : null,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _jumpRoll(base),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  Text('${i + 1} / $n', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  PctBar((i + 1) * 100 / n, AppColors.indigo, height: 4),
                ]),
              ),
            ),
          ),
          IconButton(
            tooltip: S.t('Next pending', 'اگلا باقی'),
            visualDensity: VisualDensity.compact,
            onPressed: () => _jumpPending(base),
            icon: const Icon(Icons.skip_next_rounded),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: i < n - 1
                ? () => _pc.nextPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
                : null,
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
          ),
        ]),
      ]),
    );
  }

  // ---------------- فہرست موڈ ----------------
  Widget _listView(List<Student> all) {
    final list = all.where((s) {
      final x = widget.statusOf(s);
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
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final s = list[i];
        final cur = widget.statusOf(s);
        final code = cur?.s ?? '';
        return AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            GestureDetector(onTap: () => showPhoto(context, s), child: Avatar(s, size: 52)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14), overflow: TextOverflow.ellipsis),
                Text('${S.t('S/O', 'ولد')} ${s.father}',
                    style: TextStyle(fontSize: 12, color: mutedText(context)), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Row(children: [
                  Text('${S.t('Roll', 'رول')} ${s.roll}',
                      style: TextStyle(fontSize: 11.5, color: mutedText(context), fontWeight: FontWeight.w700)),
                  if (code == 'L' && (cur?.r ?? '').isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(child: Pill(reasonLabel(cur!.r), AppColors.leave)),
                  ],
                ]),
              ]),
            ),
            _mini('P', code, s),
            const SizedBox(width: 6),
            _mini('A', code, s),
            const SizedBox(width: 6),
            _mini('L', code, s),
          ]),
        );
      },
    );
  }

  Widget _mini(String code, String current, Student s) {
    final c = statusColor(code);
    final sel = current == code;
    return GestureDetector(
      onTap: () {
        if (sel) {
          widget.onClear(s);
        } else {
          _mark(s, code);
        }
      },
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
