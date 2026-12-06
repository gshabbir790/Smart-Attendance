import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/files.dart';
import 'common.dart';

/// "PDF ڈاؤن لوڈ" اور "شیئر" کے بٹن
class PdfActions extends StatefulWidget {
  final String fileName;
  final Future<Uint8List> Function() build;
  const PdfActions({super.key, required this.fileName, required this.build});

  @override
  State<PdfActions> createState() => _PdfActionsState();
}

class _PdfActionsState extends State<PdfActions> {
  bool _busy = false;

  Future<void> _download() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await widget.build();
      final ok = await Files.saveToDownloads(widget.fileName, bytes);
      if (!mounted) return;
      if (ok) {
        toast(context, S.t('Saved in Downloads: ${widget.fileName}', 'ڈاؤن لوڈز میں محفوظ: ${widget.fileName}'), secs: 5);
      } else {
        await Files.share(widget.fileName, bytes);
      }
    } catch (e) {
      if (mounted) toast(context, S.t('PDF failed: $e', 'PDF نہیں بن سکی: $e'), secs: 6);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await widget.build();
      await Files.share(widget.fileName, bytes);
    } catch (e) {
      if (mounted) toast(context, S.t('PDF failed: $e', 'PDF نہیں بن سکی: $e'), secs: 6);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: _busy ? null : _download,
          icon: _busy
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.download_rounded),
          label: Text(S.t('Download PDF', 'PDF ڈاؤن لوڈ')),
        ),
      ),
      const SizedBox(width: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : _share,
        icon: const Icon(Icons.share_rounded, size: 18),
        label: Text(S.t('Share', 'شیئر')),
      ),
    ]);
  }
}
