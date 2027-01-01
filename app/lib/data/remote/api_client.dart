import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The API address, set at build time:
///   flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/v1
/// Release builds use the live server when it is not set, so a store build
/// can never ship with sample data. In debug, empty = sample data (no server).
const apiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: kReleaseMode ? 'https://englisom.kulmiss.com/api/v1' : '',
);

/// Talks to the Laravel API. Sends the Sanctum token on every call.
class ApiClient {
  ApiClient(String baseUrl, {String? Function()? token, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              headers: {'Accept': 'application/json'},
            ),
          ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final t = token?.call();
          if (t != null) options.headers['Authorization'] = 'Bearer $t';
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path) async {
    final r = await _dio.get<Map<String, dynamic>>(path);
    return _data(r);
  }

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final r = await _dio.post<Map<String, dynamic>>(path, data: body);
    return _data(r);
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final r = await _dio.patch<Map<String, dynamic>>(path, data: body);
    return _data(r);
  }

  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final r = await _dio.put<Map<String, dynamic>>(path, data: body);
    return _data(r);
  }

  /// Sends a saved call again (used by offline sync).
  Future<Map<String, dynamic>> send(
    String method,
    String path,
    Map<String, dynamic>? body,
  ) async {
    final r = await _dio.request<Map<String, dynamic>>(
      path,
      data: body,
      options: Options(method: method),
    );
    return _data(r);
  }

  /// Laravel resources wrap answers in {"data": ...}.
  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) {
    final body = r.data ?? const {};
    final inner = body['data'];
    return inner is Map<String, dynamic> ? inner : body;
  }
}

/// Every answer of the EngliSom API has this header (also its errors).
const apiMark = 'x-englisom-api';

/// True when our server read the request and said no, so sending the same
/// thing again will not help. Only then may a saved result be dropped.
/// False for everything else: no internet, a wrong address, a firewall, a
/// too big request, "sign in again" (401), blocked (403) or "too many
/// requests" (429). Those are sent again later.
bool isServerRefusal(Object e) {
  if (e is! DioException) return false;
  final r = e.response;
  return r != null &&
      r.headers.value(apiMark) != null &&
      const {400, 404, 409, 410, 422}.contains(r.statusCode);
}

/// True when some server answered (so the phone does have internet).
bool gotAnswer(Object e) => e is DioException && e.response != null;

/// True when the server says the sign-in is no longer valid.
bool isSignedOut(Object e) =>
    e is DioException && e.response?.statusCode == 401;

/// The error key the server sent, e.g. "not_enough_points".
String? serverErrorKey(Object e) {
  if (e is! DioException) return null;
  final data = e.response?.data;
  if (data is Map) return (data['error'] ?? data['message'])?.toString();
  return null;
}

/// The signed-in learner's API token (Sanctum). Set by sign-in.
class AuthToken extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? token) => state = token;
}

final authTokenProvider = NotifierProvider<AuthToken, String?>(AuthToken.new);

/// Null when no API_URL is set (sample data mode).
final apiClientProvider = Provider<ApiClient?>((ref) {
  if (apiBaseUrl.isEmpty) return null;
  return ApiClient(apiBaseUrl, token: () => ref.read(authTokenProvider));
});
