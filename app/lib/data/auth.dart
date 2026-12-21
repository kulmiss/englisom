import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_prefs.dart';
import 'content_repository.dart';
import 'local/database_provider.dart';
import 'progress.dart';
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
      await ref.read(tokenStoreProvider).write(token);
      ref.read(authTokenProvider.notifier).set(token);
      final user = res['user'];
      final progress = ref.read(progressProvider.notifier);
      if (user is Map<String, dynamic>) progress.applyUser(user);
      if (res['is_new'] == true) await _sendOnboardingAnswers();
      ref.invalidate(levelProvider);
      await ref.read(syncProvider.notifier).sync();
      return null;
    } catch (e) {
      if (serverErrorKey(e) == 'blocked') return SignInError.blocked;
      return isServerRefusal(e) ? SignInError.failed : SignInError.noInternet;
    }
  }

  /// Sends what the learner picked during onboarding.
  Future<void> _sendOnboardingAnswers() async {
    String? zone;
    try {
      zone = (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {}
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
      await ref.read(apiClientProvider)?.post('/auth/logout');
    } catch (_) {
      // Offline: the token is removed on the phone anyway.
    }
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await ref.read(tokenStoreProvider).delete();
    ref.read(authTokenProvider.notifier).set(null);
    await ref.read(databaseProvider)?.clearUserData();
    ref.invalidate(syncProvider);
    ref.invalidate(progressProvider);
  }
}

final authProvider = Provider<AuthService>(AuthService.new);
