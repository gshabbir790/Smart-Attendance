import 'package:url_launcher/url_launcher.dart';

/// واٹس ایپ / ایس ایم ایس بھیجنے کی سہولت
///
/// نوٹ: کسی نمبر پر واٹس ایپ ہے یا نہیں، یہ جاننے کا کوئی مفت آفیشل طریقہ نہیں۔
/// اس لیے ایپ یہ کرتی ہے: فون میں واٹس ایپ نصب ہو اور نمبر "واٹس ایپ نہیں" نشان زد نہ ہو
/// تو واٹس ایپ کھولتی ہے، ورنہ SMS۔
class Messenger {
  static bool? _waInstalled;

  /// 03xx... یا +92... کو 92xxxxxxxxxx میں بدلتا ہے؛ غلط نمبر پر خالی
  static String normalize(String phone) {
    var d = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('0092')) d = d.substring(2);
    if (d.startsWith('0')) d = '92${d.substring(1)}';
    if (d.length == 10 && d.startsWith('3')) d = '92$d';
    if (d.length < 11 || d.length > 14) return '';
    return d;
  }

  static bool valid(String phone) => normalize(phone).isNotEmpty;

  static Future<bool> waInstalled() async {
    if (_waInstalled != null) return _waInstalled!;
    try {
      _waInstalled = await canLaunchUrl(Uri.parse('whatsapp://send?phone=920000000000'));
    } catch (_) {
      _waInstalled = false;
    }
    return _waInstalled!;
  }

  static Future<bool> whatsapp(String phone, String text) async {
    final n = normalize(phone);
    if (n.isEmpty) return false;
    final uri = Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent(text)}');
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> sms(String phone, String text) async {
    final n = normalize(phone);
    if (n.isEmpty) return false;
    final uri = Uri.parse('sms:+$n?body=${Uri.encodeComponent(text)}');
    try {
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> call(String phone) async {
    final n = normalize(phone);
    if (n.isEmpty) return false;
    try {
      return await launchUrl(Uri.parse('tel:+$n'));
    } catch (_) {
      return false;
    }
  }
}
