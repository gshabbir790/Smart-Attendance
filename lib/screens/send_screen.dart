import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/student.dart';
import '../services/messenger.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// والدین کو واٹس ایپ / ایس ایم ایس بھیجنے کی قطار
class SendScreen extends StatefulWidget {
  final String title;
  final List<Student> students;
  final String Function(Student) message;
  const SendScreen({super.key, required this.title, required this.students, required this.message});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final Store st = Store.instance;
  final Set<String> _sent = {};

  Future<void> _send(Student s, {String? force}) async {
    final msg = widget.message(s);
    if (!Messenger.valid(s.phone)) {
      toast(context, S.t('No valid mobile number', 'درست موبائل نمبر موجود نہیں'));
      return;
    }
    var how = 'fail';
    if (force == 'sms') {
      how = await Messenger.sms(s.phone, msg) ? 'sms' : 'fail';
    } else if (force == 'wa') {
      how = await Messenger.whatsapp(s.phone, msg) ? 'wa' : 'fail';
    } else {
      final wa = !s.noWa && await Messenger.waInstalled();
      if (wa) {
        how = await Messenger.whatsapp(s.phone, msg) ? 'wa' : 'fail';
      }
      if (how == 'fail') {
        how = await Messenger.sms(s.phone, msg) ? 'sms' : 'fail';
      }
    }
    if (!mounted) return;
    if (how == 'fail') {
      toast(context, S.t('Could not open WhatsApp / SMS', 'واٹس ایپ / ایس ایم ایس نہیں کھل سکا'));
      return;
    }
    setState(() => _sent.add(s.id));
    if (how == 'wa') {
      toast(
        context,
        S.t('Number not on WhatsApp? Switch to SMS.', 'اس نمبر پر واٹس ایپ نہیں؟ ایس ایم ایس پر جائیں۔'),
        secs: 12,
        action: SnackBarAction(
          label: S.t('Use SMS', 'ایس ایم ایس'),
          onPressed: () {
            s.noWa = true;
            st.updateStudent();
            Messenger.sms(s.phone, msg);
          },
        ),
      );
    }
  }

  Future<void> _next() async {
    for (final s in widget.students) {
      if (!_sent.contains(s.id) && Messenger.valid(s.phone)) {
        await _send(s);
        return;
      }
    }
    if (mounted) toast(context, S.t('All messages sent', 'تمام پیغامات بھیجے جا چکے'));
  }

  void _preview(Student s) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(s.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: softFill(ctx), borderRadius: BorderRadius.circular(14)),
              child: Text(widget.message(s), style: const TextStyle(height: 1.5)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.students;
    final withNum = list.where((s) => Messenger.valid(s.phone)).length;
    return Scaffold(
      appBar: appBar(context, widget.title),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _next,
        icon: const Icon(Icons.send_rounded),
        label: Text(S.t('Send next', 'اگلا بھیجیں')),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: AppCard(
            color: AppColors.indigo.withOpacity(0.10),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.indigo),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  S.t(
                    'Sent ${_sent.length} of $withNum. WhatsApp opens if installed, otherwise SMS. Tap "Send next" and press Send in the opened app.',
                    'بھیجے گئے ${_sent.length} از $withNum۔ واٹس ایپ نصب ہو تو وہ کھلے گا، ورنہ ایس ایم ایس۔ "اگلا بھیجیں" دبائیں اور کھلی ایپ میں Send دبائیں۔',
                  ),
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyState(Icons.send_rounded, S.t('No students to message', 'پیغام کے لیے کوئی طالب علم نہیں'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    final ok = Messenger.valid(s.phone);
                    final done = _sent.contains(s.id);
                    return AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      onTap: () => _preview(s),
                      child: Row(children: [
                        Avatar(s, size: 46),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                            Text(ok ? s.phone : S.t('No number', 'نمبر نہیں'),
                                style: TextStyle(fontSize: 12, color: ok ? mutedText(context) : AppColors.absent)),
                            if (s.noWa) Pill(S.t('No WhatsApp', 'واٹس ایپ نہیں'), AppColors.leave),
                          ]),
                        ),
                        if (done) const Icon(Icons.check_circle_rounded, color: AppColors.present),
                        IconButton(
                          tooltip: 'WhatsApp',
                          onPressed: ok ? () => _send(s, force: 'wa') : null,
                          icon: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
                        ),
                        IconButton(
                          tooltip: 'SMS',
                          onPressed: ok ? () => _send(s, force: 'sms') : null,
                          icon: const Icon(Icons.sms_rounded, color: AppColors.indigo),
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
