import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app_info.dart';
import '../l10n/strings.dart';
import '../services/files.dart';
import '../services/store.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _edit(BuildContext c, String title, String key, {bool number = false}) async {
    final st = Store.instance;
    final v = await askText(c, title, st.sv(key), type: number ? TextInputType.number : TextInputType.text);
    if (v == null) return;
    if (number) {
      final n = int.tryParse(v);
      if (n == null || n < 1 || n > 100) return;
      st.setSetting(key, n);
    } else {
      st.setSetting(key, v);
    }
  }

  Widget _tile(BuildContext c, IconData icon, String title, String sub, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: sub.isEmpty ? null : Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Future<void> _backup(BuildContext c, {required bool share}) async {
    final st = Store.instance;
    final bytes = utf8.encode(st.exportJson());
    final name = 'Attendance_Backup_${D.key(DateTime.now())}.json';
    if (share) {
      await Files.share(name, bytes, mime: 'application/json');
      return;
    }
    final ok = await Files.saveToDownloads(name, bytes, mime: 'application/json');
    if (!c.mounted) return;
    if (ok) {
      toast(c, S.t('Backup saved in Downloads: $name', 'بیک اپ ڈاؤن لوڈز میں محفوظ: $name'), secs: 5);
    } else {
      await Files.share(name, bytes, mime: 'application/json');
    }
  }

  Future<void> _restore(BuildContext c) async {
    final ok = await confirm(
      c,
      S.t('Restore backup?', 'بیک اپ بحال کریں؟'),
      S.t('Current data will be replaced by the backup file.', 'موجودہ ڈیٹا بیک اپ فائل سے بدل جائے گا۔'),
      ok: S.t('Restore', 'بحال کریں'),
    );
    if (!ok) return;
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
      if (r == null || r.files.isEmpty || r.files.first.bytes == null) return;
      final done = await Store.instance.importJson(utf8.decode(r.files.first.bytes!));
      if (c.mounted) {
        toast(c, done ? S.t('Backup restored', 'بیک اپ بحال ہو گیا') : S.t('Invalid backup file', 'بیک اپ فائل درست نہیں'));
      }
    } catch (_) {
      if (c.mounted) toast(c, S.t('Could not read file', 'فائل نہیں پڑھی جا سکی'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = Store.instance;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        return Scaffold(
          appBar: appBar(context, S.t('Settings', 'سیٹنگز')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 30), children: [
            SectionTitle(S.t('School', 'ادارہ')),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _tile(context, Icons.school_rounded, S.t('School name', 'ادارے کا نام'), st.school,
                    () => _edit(context, S.t('School name', 'ادارے کا نام'), 'school')),
                _tile(context, Icons.class_rounded, S.t('Class', 'کلاس'), st.className,
                    () => _edit(context, S.t('Class', 'کلاس'), 'className')),
                _tile(context, Icons.date_range_rounded, S.t('Session', 'سیشن'), st.sv('session'),
                    () => _edit(context, S.t('Session', 'سیشن'), 'session')),
                _tile(context, Icons.person_rounded, S.t('Teacher / Principal name (in messages)', 'استاد / پرنسپل کا نام (پیغام میں)'),
                    st.sv('teacher'), () => _edit(context, S.t('Teacher name', 'استاد کا نام'), 'teacher')),
              ]),
            ),
            SectionTitle('Appearance'),
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Theme', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<int>(value: 0, label: Text('System')),
                  ButtonSegment<int>(value: 1, label: Text('Light')),
                  ButtonSegment<int>(value: 2, label: Text('Dark')),
                ],
                selected: {st.iv('theme')},
                onSelectionChanged: (v) => st.setSetting('theme', v.first),
              ),
            ])),
            const SizedBox(height: 10),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _tile(context, Icons.grading_rounded, S.t('Default pass percentage', 'پاس فیصد (ڈیفالٹ)'), '${st.iv('passPct')}%',
                    () => _edit(context, S.t('Pass percentage', 'پاس فیصد'), 'passPct', number: true)),
                _tile(context, Icons.warning_amber_rounded, S.t('Low attendance alert below', 'کم حاضری کی حد'), '${st.iv('alertPct')}%',
                    () => _edit(context, S.t('Alert percentage', 'الرٹ فیصد'), 'alertPct', number: true)),
              ]),
            ),
            SectionTitle(S.t('Backup & data', 'بیک اپ اور ڈیٹا')),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _tile(context, Icons.download_rounded, S.t('Save backup to Downloads', 'بیک اپ ڈاؤن لوڈز میں محفوظ کریں'),
                    S.t('All attendance, tests and student edits', 'تمام حاضری، ٹیسٹ اور تبدیلیاں'), () => _backup(context, share: false)),
                _tile(context, Icons.share_rounded, S.t('Share backup', 'بیک اپ شیئر کریں'), '', () => _backup(context, share: true)),
                _tile(context, Icons.restore_rounded, S.t('Restore from backup', 'بیک اپ سے بحال کریں'), '', () => _restore(context)),
                _tile(context, Icons.delete_sweep_rounded, S.t('Delete all attendance & tests', 'تمام حاضری اور ٹیسٹ حذف کریں'),
                    S.t('Student list is kept', 'طلبہ کی فہرست محفوظ رہے گی'), () async {
                  final ok = await confirm(
                    context,
                    S.t('Delete all?', 'سب حذف کریں؟'),
                    S.t('This cannot be undone. Make a backup first.', 'یہ واپس نہیں ہو سکتا۔ پہلے بیک اپ بنا لیں۔'),
                    ok: S.t('Delete', 'حذف'),
                  );
                  if (ok) await st.resetAttendanceAndTests();
                }),
              ]),
            ),
            const SizedBox(height: 18),
            Center(child: Text('$kAppName v$kAppVersion', style: TextStyle(color: mutedText(context), fontSize: 12))),
          ]),
        );
      },
    );
  }
}
