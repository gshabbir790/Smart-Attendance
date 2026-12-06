import 'dart:io';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/student.dart';
import '../theme/app_theme.dart';

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color cardColor(BuildContext c) => isDark(c) ? const Color(0xFF16203A) : Colors.white;
Color mutedText(BuildContext c) => isDark(c) ? Colors.white60 : const Color(0xFF64708A);
Color softFill(BuildContext c) => isDark(c) ? const Color(0xFF1E2A47) : const Color(0xFFEAEFF8);

Color statusColor(String s) {
  switch (s) {
    case 'P':
      return AppColors.present;
    case 'A':
      return AppColors.absent;
    case 'L':
      return AppColors.leave;
    default:
      return Colors.grey;
  }
}

String statusLabel(String s) {
  switch (s) {
    case 'P':
      return S.t('Present', 'حاضر');
    case 'A':
      return S.t('Absent', 'غیر حاضر');
    case 'L':
      return S.t('Leave', 'رخصت');
    default:
      return S.t('Pending', 'باقی');
  }
}

void toast(BuildContext c, String msg, {SnackBarAction? action, int secs = 3}) {
  final m = ScaffoldMessenger.of(c);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg),
    behavior: SnackBarBehavior.floating,
    duration: Duration(seconds: secs),
    action: action,
  ));
}

PreferredSizeWidget appBar(BuildContext c, String title, {List<Widget>? actions, bool back = true}) {
  return AppBar(
    automaticallyImplyLeading: back,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    backgroundColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    actions: actions,
  );
}

InputDecoration deco(BuildContext c, String label, {IconData? icon, String? hint}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon),
    filled: true,
    fillColor: softFill(c),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
  );
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.color,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? cardColor(context),
        borderRadius: r,
        boxShadow: isDark(context)
            ? const []
            : const [BoxShadow(color: Color(0x140F1F3D), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  final Student s;
  final double size;
  final bool circle;
  const Avatar(this.s, {super.key, this.size = 48, this.circle = true});

  @override
  Widget build(BuildContext context) {
    final radius = circle ? size / 2 : size * 0.18;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: s.photoPath.isNotEmpty && File(s.photoPath).existsSync()
          ? Image.file(
        File(s.photoPath),
        width: size,
        height: circle ? size : size * 1.3,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Container(
          width: size, height: circle ? size : size * 1.3,
          color: AppColors.indigo.withOpacity(0.15), alignment: Alignment.center,
          child: Text(s.initials, style: TextStyle(fontWeight: FontWeight.w800,
            fontSize: size * 0.34, color: AppColors.indigo)),
        ),
      )
          : s.bundledPhoto ? Image.asset(
        s.photo,
        width: size,
        height: circle ? size : size * 1.3,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: circle ? size : size * 1.3,
          color: AppColors.indigo.withOpacity(0.15),
          alignment: Alignment.center,
          child: Text(s.initials,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * 0.34, color: AppColors.indigo)),
        ),
      ) : Container(
        width: size, height: circle ? size : size * 1.3,
        color: AppColors.indigo.withOpacity(0.15), alignment: Alignment.center,
        child: Text(s.initials, style: TextStyle(fontWeight: FontWeight.w800,
          fontSize: size * 0.34, color: AppColors.indigo)),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Pill(this.text, this.color, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
        Flexible(
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
  }
}

class StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  const StatTile({super.key, required this.icon, required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: mutedText(context)), overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 54, color: mutedText(context).withOpacity(0.6)),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: mutedText(context), fontSize: 14)),
        ]),
      ),
    );
  }
}

/// پیمانہ (فیصد بار)
class PctBar extends StatelessWidget {
  final double value; // 0..100
  final Color color;
  final double height;
  const PctBar(this.value, this.color, {super.key, this.height = 7});

  @override
  Widget build(BuildContext context) {
    final f = (value / 100).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(children: [
        Container(height: height, color: color.withOpacity(0.15)),
        FractionallySizedBox(widthFactor: f, child: Container(height: height, color: color)),
      ]),
    );
  }
}

Color pctColor(double p, {double warn = 75}) {
  if (p >= 90) return AppColors.present;
  if (p >= warn) return AppColors.teal;
  if (p >= 50) return AppColors.leave;
  return AppColors.absent;
}

Future<bool> confirm(BuildContext c, String title, String body, {String ok = 'OK'}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(S.t('Cancel', 'منسوخ'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
      ],
    ),
  );
  return r == true;
}

Future<String?> askText(BuildContext c, String title, String initial,
    {TextInputType type = TextInputType.text, String? hint}) async {
  final ctl = TextEditingController(text: initial);
  final r = await showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: ctl, keyboardType: type, autofocus: true, decoration: deco(ctx, hint ?? title)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(S.t('Cancel', 'منسوخ'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: Text(S.t('Save', 'محفوظ'))),
      ],
    ),
  );
  return r;
}

// ---------- غیر حاضری کی وجوہات ----------
const kReasons = <List<String>>[
  ['Sick', 'بیمار'],
  ['Family matter', 'گھریلو مسئلہ'],
  ['Wedding / function', 'شادی / تقریب'],
  ['Transport problem', 'سواری کا مسئلہ'],
  ['Weather', 'موسم'],
  ['Labour / work', 'مزدوری / کام'],
  ['Not informed', 'اطلاع نہیں دی'],
  ['Application submitted', 'درخواست جمع کرا دی گئی'],
];

String reasonLabel(String r) {
  for (final x in kReasons) {
    if (x[0] == r) return S.t(x[0], x[1]);
  }
  if (r == 'Other') return S.t('Other', 'دیگر');
  return r;
}

/// وجہ منتخب کریں۔ null = منسوخ، '' = بغیر وجہ
Future<String?> pickReason(BuildContext context, {String current = '', bool leave = false}) {
  final ctl = TextEditingController();
  final known = kReasons.any((x) => x[0] == current);
  if (current.isNotEmpty && !known) ctl.text = current;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(
              leave ? S.t('Reason for leave', 'رخصت کی وجہ') : S.t('Reason for absence', 'غیر حاضری کی وجہ'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final x in kReasons)
                ChoiceChip(
                  label: Text(S.t(x[0], x[1])),
                  selected: current == x[0],
                  onSelected: (_) => Navigator.pop(ctx, x[0]),
                ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: ctl,
              decoration: deco(ctx, S.t('Other reason (type)', 'کوئی اور وجہ لکھیں'), icon: Icons.edit_note),
              onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, ''),
                  child: Text(S.t('Skip (no reason)', 'بغیر وجہ')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
                  child: Text(S.t('Save', 'محفوظ کریں')),
                ),
              ),
            ]),
          ]),
        ),
      );
    },
  );
}

void showPhoto(BuildContext context, Student s) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Avatar(s, size: 240, circle: false),
        const SizedBox(height: 12),
        Text(s.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
        Text('S/O ${s.father}', style: const TextStyle(color: Colors.white70)),
      ]),
    ),
  );
}
