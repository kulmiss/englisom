import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App settings that the admin sets in the panel.
/// Mock values until the API is ready.
class AppSettings {
  const AppSettings({
    this.maxHearts = 5,
    this.heartRefillMinutes = 240,
    this.heartRefillPrice = 350,
    this.streakFreezePrice = 200,
    this.whatsappNumber = '',
  });

  final int maxHearts;

  /// Minutes until 1 heart comes back.
  final int heartRefillMinutes;

  /// Points (Dhibco) to fill all hearts.
  final int heartRefillPrice;
  final int streakFreezePrice;

  /// WhatsApp support number in international form, e.g. 2526xxxxxxx.
  final String whatsappNumber;
}

final settingsProvider = Provider<AppSettings>((ref) => const AppSettings());
