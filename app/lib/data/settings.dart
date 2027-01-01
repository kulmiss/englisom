import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/so.dart';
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
    num pointsMultiplier = 1,
    this.multiplierEndsAt,
    this.points = const PointsRules(),
    this.texts = const {},
    this.fresh = false,
    this.forSale,
  }) : _multiplier = pointsMultiplier;

  final int maxHearts;

  /// Minutes until 1 heart comes back.
  final int heartRefillMinutes;

  /// Points (Dhibco) to fill all hearts.
  final int heartRefillPrice;
  final int streakFreezePrice;

  /// Keys of the shop items that are for sale. Null when the server did not
  /// say (sample data): then everything is.
  final Set<String>? forSale;

  /// False when the admin turned the item off ("For sale" in the panel).
  bool sells(String key) => forSale?.contains(key) ?? true;

  /// WhatsApp support number in international form, e.g. 2526xxxxxxx.
  final String whatsappNumber;
  final String minAppVersion;
  final bool maintenance;

  /// 2 during a double-points event.
  final num _multiplier;

  /// When the double-points event ends (null: no end sent).
  final DateTime? multiplierEndsAt;

  /// 2 during a double-points event. It stops at the event's end, also when
  /// the phone is offline and still has the settings saved during it (the
  /// server counts points by the time the lesson was done).
  num get pointsMultiplier {
    final end = multiplierEndsAt;
    return end == null || DateTime.now().isBefore(end) ? _multiplier : 1;
  }

  /// How points are counted.
  final PointsRules points;

  /// True when this came from the server now, not from the saved copy.
  /// Only then the app may be closed for maintenance or an update, so a
  /// learner who is offline is never locked out by an old answer.
  final bool fresh;

  /// App texts edited in the admin panel (key -> Somali).
  final Map<String, String> texts;

  factory AppSettings.fromJson(Map<String, dynamic> j, {bool fresh = false}) {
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
      multiplierEndsAt: j['points_multiplier_ends_at'] is String
          ? DateTime.tryParse(j['points_multiplier_ends_at'] as String)
          : null,
      points: PointsRules.fromJson(j['points']),
      fresh: fresh,
      texts: {
        for (final e in ((j['texts'] as Map?) ?? const {}).entries)
          '${e.key}': '${e.value}',
      },
      forSale: j['shop'] is List
          ? {
              for (final item in j['shop'] as List)
                if (item is Map) '${item['key']}',
            }
          : null,
    );
  }
}

/// How the server counts points (admin Settings page), so the app shows the
/// same numbers before the server has answered.
class PointsRules {
  const PointsRules({
    this.perLesson = 10,
    this.perCorrect = 1,
    this.retryPercent = 50,
    this.reviewPercent = 50,
  });

  final int perLesson;
  final int perCorrect;
  final int retryPercent;
  final int reviewPercent;

  factory PointsRules.fromJson(Object? json) {
    final j = json is Map ? json : const {};
    int read(String key, int fallback) => (j[key] as num?)?.toInt() ?? fallback;
    const d = PointsRules();
    return PointsRules(
      perLesson: read('per_lesson', d.perLesson),
      perCorrect: read('per_correct_answer', d.perCorrect),
      retryPercent: read('retry_percent', d.retryPercent),
      reviewPercent: read('review_percent', d.reviewPercent),
    );
  }

  /// Points for a finished lesson or review with [correct] different right
  /// answers (each word counts once).
  int total({
    required int correct,
    required bool retry,
    required bool review,
    num multiplier = 1,
  }) {
    final base = review
        ? correct * perCorrect * reviewPercent ~/ 100
        : (correct * perCorrect + perLesson) *
              (retry ? retryPercent : 100) ~/
              100;
    return (base * multiplier).toInt();
  }

  /// Points for passing a unit test (nothing extra for finishing).
  int unitTest({required int correct, num multiplier = 1}) =>
      (correct * perCorrect * multiplier).toInt();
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
      _apply(AppSettings.fromJson(jsonDecode(saved) as Map<String, dynamic>));
    }
    await refresh();
  }

  void _apply(AppSettings s) {
    So.custom = s.texts;
    state = s;
  }

  /// The last answer of the server, as it was sent.
  Map<String, dynamic>? _json;
  Future<void>? _refreshing;

  /// Asks the server for the latest settings (one request at a time).
  Future<void> refresh() =>
      _refreshing ??= _fetch().whenComplete(() => _refreshing = null);

  Future<void> _fetch() async {
    final api = ref.read(apiClientProvider);
    if (api == null) return;
    try {
      final json = await api.get('/config');
      _json = json;
      _apply(AppSettings.fromJson(json, fresh: true));
      await ref.read(databaseProvider)?.saveValue(_key, jsonEncode(json));
    } catch (_) {
      // Offline: keep the saved settings, but do not keep the app closed.
      if (state.fresh) _apply(AppSettings.fromJson(_json!));
    }
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
