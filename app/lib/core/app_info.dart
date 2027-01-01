import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/api_client.dart';

/// The version of this app, e.g. "1.0.0". Set in main(); empty in tests.
final appVersionProvider = Provider<String>((ref) => '');

const playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.kulmis.englisom';

/// A page on the same server as the API, e.g. "privacy". Null without one.
Uri? sitePage(String path) =>
    apiBaseUrl.isEmpty ? null : Uri.parse(apiBaseUrl).resolve('/$path');

/// True when [version] is older than [minimum] ("1.2.0" < "1.10.0").
/// Unknown or strange versions are never "too old".
bool isOlderVersion(String version, String minimum) {
  List<int>? read(String v) {
    final parts = v.trim().split('+').first.split('.');
    final numbers = [for (final p in parts) ?int.tryParse(p)];
    return numbers.length == parts.length ? numbers : null;
  }

  final a = read(version);
  final b = read(minimum);
  if (a == null || b == null) return false;
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x < y;
  }
  return false;
}
