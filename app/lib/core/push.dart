import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/api_client.dart';
import 'app_info.dart';
import 'l10n/so.dart';

/// The Firebase values of the Android app, set at build time (see
/// config/release.example.json). They are empty until the project owner has
/// made a Firebase project; then the app simply has no push messages.
const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _appId = String.fromEnvironment('FIREBASE_APP_ID');
const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

const pushIsSetUp =
    _apiKey != '' && _appId != '' && _senderId != '' && _projectId != '';

/// The Android channel for messages from the server (the same id as
/// PushService::CHANNEL and the manifest).
const newsChannelId = 'news';

/// Messages from the server: news, the weekly summary, "Plus ends soon".
abstract class Push {
  /// This phone's address for messages, or null when it has none.
  Future<String?> token();

  /// A new address (Firebase changes it now and then).
  Stream<String> get newTokens;

  /// No more messages on this phone (the learner signed out).
  Future<void> forget();
}

/// Used in tests and when Firebase is not set up: does nothing.
class NoPush implements Push {
  const NoPush();
  @override
  Future<String?> token() async => null;
  @override
  Stream<String> get newTokens => const Stream.empty();
  @override
  Future<void> forget() async {}
}

/// Uses the token API: the server sends to tokens. The newer registration by
/// installation id is off by default in Firebase and would switch tokens off.
class FirebasePush implements Push {
  final _notes = FlutterLocalNotificationsPlugin();
  final _changes = StreamController<String>.broadcast();
  Future<bool>? _ready;

  static final _details = AndroidNotificationDetails(
    newsChannelId,
    So.newsChannel,
    importance: Importance.defaultImportance,
  );

  Future<bool> _setUp() => _ready ??= () async {
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _senderId,
          projectId: _projectId,
        ),
      );
      await _notes
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            AndroidNotificationChannel(newsChannelId, So.newsChannel),
          );
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen(
        _changes.add,
        onError: (_) {},
      );
      // Android shows messages itself, but not while the app is open.
      FirebaseMessaging.onMessage.listen(_show);
      return true;
    } catch (_) {
      // For example a phone without Google Play services.
      return false;
    }
  }();

  Future<void> _show(RemoteMessage m) async {
    final n = m.notification;
    if (n == null) return;
    try {
      await _notes.show(
        id: 1000 + m.hashCode % 1000,
        title: n.title,
        body: n.body,
        notificationDetails: NotificationDetails(android: _details),
      );
    } catch (_) {}
  }

  @override
  Future<String?> token() async {
    if (!await _setUp()) return null;
    try {
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null; // Offline: asked again next time.
    }
  }

  @override
  Stream<String> get newTokens => _changes.stream;

  @override
  Future<void> forget() async {
    if (_ready == null) return;
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }
}

/// Set in main() to [FirebasePush] when Firebase is set up.
final pushProvider = Provider<Push>((ref) => const NoPush());

/// Tells the server where to send messages for the signed-in learner.
class PushRegistration {
  PushRegistration(this.ref) {
    final sub = ref.read(pushProvider).newTokens.listen(_send);
    ref.onDispose(sub.cancel);
  }

  final Ref ref;

  /// The address the server has now (null = not sent since the app started).
  String? sentToken;

  /// Safe to call often: the address is sent once per app start.
  Future<void> register() async {
    if (sentToken != null || ref.read(authTokenProvider) == null) return;
    final token = await ref.read(pushProvider).token();
    if (token != null) await _send(token);
  }

  Future<void> _send(String token) async {
    final api = ref.read(apiClientProvider);
    if (api == null || ref.read(authTokenProvider) == null) return;
    final version = ref.read(appVersionProvider);
    try {
      await api.post('/devices', {
        'fcm_token': token,
        if (version.isNotEmpty) 'app_version': version,
      });
      sentToken = token;
    } catch (_) {
      // Offline: sent again the next time the app opens.
    }
  }

  /// After sign-out: this phone gets no messages for the old learner.
  Future<void> forget() async {
    sentToken = null;
    await ref.read(pushProvider).forget();
  }
}

final pushRegistrationProvider = Provider<PushRegistration>(
  PushRegistration.new,
);
