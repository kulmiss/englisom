import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/database_provider.dart';
import 'remote/api_client.dart';

/// App settings that the admin sets in the panel (GET /config).
class AppSettings {
  const AppSettings({
    this.maxHearts = 5,
    this.heartRefillMinutes = 240,
    this.heartRefillPrice = 350,
    this.streakFreezePrice = 200,
    this.whatsappNumber = '',
    this.minAppVersion = '1.0.0',
    this.maintenance = false,
    this.pointsMultiplier = 1,
    this.texts = const {},
  });

  final int maxHearts;

  /// Minutes until 1 heart comes back.
  final int heartRefillMinutes;

  /// Points (Dhibco) to fill all hearts.
  final int heartRefillPrice;
  final int streakFreezePrice;

  /// WhatsApp support number in international form, e.g. 2526xxxxxxx.
  final String whatsappNumber;
  final String minAppVersion;
  final bool maintenance;

  /// 2 during a double-points event.
  final num pointsMultiplier;

  /// App texts edited in the admin panel (key -> Somali).
  final Map<String, String> texts;

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    int price(String key, int fallback) {
      for (final item in (j['shop'] as List? ?? const [])) {
        final m = item as Map<String, dynamic>;
        if (m['key'] == key) return (m['price_points'] as num).toInt();
      }
      return fallback;
    }

    return AppSettings(
      maxHearts: (j['hearts_max'] as num?)?.toInt() ?? 5,
      heartRefillMinutes: (j['heart_refill_minutes'] as num?)?.toInt() ?? 240,
      heartRefillPrice: price('hearts_refill', 350),
      streakFreezePrice: price('streak_freeze', 200),
      whatsappNumber: (j['whatsapp_number'] as String?) ?? '',
      minAppVersion: (j['min_app_version'] as String?) ?? '1.0.0',
      maintenance: (j['maintenance_mode'] as bool?) ?? false,
      pointsMultiplier: (j['points_multiplier'] as num?) ?? 1,
      texts: {
        for (final e in ((j['texts'] as Map?) ?? const {}).entries)
          '${e.key}': '${e.value}',
      },
    );
  }
}

/// Opens the saved settings at once, then loads the latest from the server.
class SettingsNotifier extends Notifier<AppSettings> {
  static const _key = 'config';

  @override
  AppSettings build() {
    if (ref.watch(apiClientProvider) != null) _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final db = ref.read(databaseProvider);
    final saved = await db?.readValue(_key);
    if (saved != null) {
      state = AppSettings.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    }
    await refresh();
  }

  Future<void> refresh() async {
    final api = ref.read(apiClientProvider);
    if (api == null) return;
    try {
      final json = await api.get('/config');
      state = AppSettings.fromJson(json);
      await ref.read(databaseProvider)?.saveValue(_key, jsonEncode(json));
    } catch (_) {
      // Offline: keep the saved settings.
    }
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
