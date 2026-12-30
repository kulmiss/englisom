import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/push.dart';
import '../core/reminders.dart';
import '../features/stories/story_data.dart';
import 'app_prefs.dart';
import 'content_repository.dart';
import 'local/database_provider.dart';
import 'mistakes.dart';
import 'progress.dart';
import 'quests.dart';
import 'remote/api_client.dart';
import 'sync.dart';

/// The Web client id from Google Cloud (OAuth), set at build time:
///   --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
/// The backend checks the Google id token against the same id.
const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

/// Where the API token is kept on the phone.
abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Encrypted storage (Android Keystore).
class SecureTokenStore implements TokenStore {
  static const _storage = FlutterSecureStorage();
  static const _key = 'api_token';

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// Memory only (tests).
class MemoryTokenStore implements TokenStore {
  String? _token;
  @override
  Future<String?> read() async => _token;
  @override
  Future<void> write(String token) async => _token = token;
  @override
  Future<void> delete() async => _token = null;
}

final tokenStoreProvider = Provider<TokenStore>((ref) => MemoryTokenStore());

/// Gets a Google id token. Swapped out in tests.
typedef GoogleIdToken = Future<String?> Function();

Future<String?> _googleIdToken() async {
  final google = GoogleSignIn.instance;
  await google.initialize(
    serverClientId: googleServerClientId.isEmpty ? null : googleServerClientId,
  );
  final account = await google.authenticate();
  return account.authentication.idToken;
}

final googleIdTokenProvider = Provider<GoogleIdToken>((ref) => _googleIdToken);

/// The phone's time zone, e.g. "Africa/Mogadishu". Null when unknown.
final phoneTimezoneProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      return null;
    }
  },
);

/// Why a sign-in did not work.
enum SignInError { cancelled, noInternet, blocked, failed }

class AuthService {
  AuthService(this.ref);
  final Ref ref;

  bool get hasServer => ref.read(apiClientProvider) != null;
  bool get signedIn => ref.read(authTokenProvider) != null;

  /// Puts back the saved token when the app starts.
  Future<void> restore() async {
    final token = await ref.read(tokenStoreProvider).read();
    if (token != null) ref.read(authTokenProvider.notifier).set(token);
  }

  /// Google sign-in, then the backend gives us a Sanctum token.
  /// Returns null when it worked.
  Future<SignInError?> signInWithGoogle() async {
    final api = ref.read(apiClientProvider);
    if (api == null) return SignInError.failed;
    String? idToken;
    try {
      idToken = await ref.read(googleIdTokenProvider)();
    } catch (_) {
      return SignInError.cancelled;
    }
    if (idToken == null) return SignInError.cancelled;
    try {
      final res = await api.post('/auth/google', {
        'id_token': idToken,
        'device_name': 'android',
      });
      final token = res['token'] as String;
      final user = res['user'];
      await _forgetOtherLearner(user is Map ? user['id'] : null);
      await ref.read(tokenStoreProvider).write(token);
      ref.read(authTokenProvider.notifier).set(token);
      final progress = ref.read(progressProvider.notifier);
      // Picked during onboarding. A new account has the server's default
      // goal, which must not replace the learner's choice.
      final goal = ref.read(progressProvider).dailyGoal;
      if (user is Map<String, dynamic>) progress.applyUser(user);
      if (res['is_new'] == true) {
        progress.setDailyGoal(goal, send: false);
        await _sendOnboardingAnswers();
      }
      ref.invalidate(levelProvider);
      await ref.read(syncProvider.notifier).sync();
      // Always after a sign-in: the old sign-in may have ended without a
      // sign-out (expired), and its learner must not get this phone's pushes.
      ref.read(pushRegistrationProvider)
        ..sentToken = null
        ..register();
      return null;
    } catch (e) {
      if (serverErrorKey(e) == 'blocked') return SignInError.blocked;
      return gotAnswer(e) ? SignInError.failed : SignInError.noInternet;
    }
  }

  /// Sends what the learner picked during onboarding.
  Future<void> _sendOnboardingAnswers() async {
    final zone = await ref.read(phoneTimezoneProvider)();
    final prefs = ref.read(appPrefsProvider);
    final p = ref.read(progressProvider);
    final t = prefs.reminder;
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    await ref.read(syncProvider.notifier).recordCall('PATCH', '/me', {
      'daily_goal': p.dailyGoal,
      'reminder_time': '$hh:$mm',
      'timezone': ?zone,
      'learning_reason': ?prefs.learningReason,
    });
  }

  /// Signs out and removes the learner's data from the phone.
  /// Downloaded lessons stay, so the next sign-in is fast.
  Future<void> signOut() async {
    // Send unsaved lessons first, so they are not lost.
    try {
      await ref.read(syncProvider.notifier).sync();
    } catch (_) {}
    try {
      // With the push address, so the server forgets this phone too.
      final pushToken = ref.read(pushRegistrationProvider).sentToken;
      await ref.read(apiClientProvider)?.post('/auth/logout', {
        'fcm_token': ?pushToken,
      });
    } catch (_) {
      // Offline: the token is removed on the phone anyway.
    }
    await ref.read(pushRegistrationProvider).forget();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await ref.read(tokenStoreProvider).delete();
    ref.read(authTokenProvider.notifier).set(null);
    await _clearLocalData();
    // No study reminders for a phone with nobody signed in.
    await ref
        .read(remindersProvider)
        .plan(
          on: false,
          time: ref.read(appPrefsProvider).reminder,
          studiedToday: false,
        );
  }

  /// Removes the learner's own data from the phone: progress, unsent
  /// results, mistakes, finished stories and today's quests.
  /// Downloaded lessons stay.
  Future<void> _clearLocalData() async {
    await ref.read(databaseProvider)?.clearUserData();
    ref.read(questsProvider.notifier).clear();
    await ref
        .read(sharedPrefsProvider)
        ?.remove(ProgressNotifier.reviewHeartsKey);
    await ref.read(sharedPrefsProvider)?.remove(ProgressNotifier.retriedKey);
    ref.invalidate(syncProvider);
    ref.invalidate(progressProvider);
    ref.invalidate(mistakesProvider);
    ref.invalidate(storiesDoneProvider);
  }

  /// When a different learner signs in than last time (for example after
  /// the old sign-in ended), the old learner's data must not go to the new
  /// account: remove it first.
  Future<void> _forgetOtherLearner(Object? userId) async {
    final id = userId is num ? userId.toInt() : int.tryParse('$userId');
    if (id == null) return;
    final sp = ref.read(sharedPrefsProvider);
    final last = sp?.getInt(_lastUserKey);
    if (last != null && last != id) await _clearLocalData();
    await sp?.setInt(_lastUserKey, id);
  }

  static const _lastUserKey = 'lastUserId';
}

final authProvider = Provider<AuthService>(AuthService.new);
