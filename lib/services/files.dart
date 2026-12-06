import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class Files {
  static const _ch = MethodChannel('attendance/files');

  /// Downloads فولڈر میں محفوظ کرتا ہے (Android 10 یا نئے پر)
  static Future<bool> saveToDownloads(String name, List<int> bytes, {String mime = 'application/pdf'}) async {
    try {
      final r = await _ch.invokeMethod<bool>('saveToDownloads', {
        'name': name,
        'bytes': Uint8List.fromList(bytes),
        'mime': mime,
      });
      return r ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> share(String name, List<int> bytes, {String mime = 'application/pdf'}) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path, mimeType: mime)], subject: name);
  }
}
