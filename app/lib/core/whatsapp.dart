import 'package:url_launcher/url_launcher.dart';

/// Opens a WhatsApp chat with [number] and a ready message.
/// Returns false if the number is empty or WhatsApp could not open.
Future<bool> openWhatsApp(String number, String message) async {
  final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return false;
  final uri = Uri.parse(
    'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
  );
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
