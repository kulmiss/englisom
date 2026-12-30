import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/pictures.dart';
import 'models.dart';

/// Pictures and recordings that the admin uploaded, saved on the phone so
/// lessons are complete without internet.
class MediaCache {
  MediaCache(this.folder, {Dio? dio, Future<bool> Function()? onMobileData})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 30),
            ),
          ),
      _onMobileData = onMobileData ?? _phoneOnMobileData;

  final Directory folder;
  final Dio _dio;
  final Future<bool> Function() _onMobileData;

  /// Names of the files that are complete.
  final _files = <String>{};
  bool _busy = false;

  /// Reads which files are already there. Call once at the start.
  Future<void> open() async {
    try {
      await folder.create(recursive: true);
      await for (final f in folder.list()) {
        final name = f.uri.pathSegments.last;
        if (f is! File) continue;
        if (name.endsWith(_partEnd)) {
          // Half a download from when the app was closed: it starts again.
          await f.delete();
        } else {
          _files.add(name);
        }
      }
    } catch (_) {
      // No space or no access: the app works without the saved files.
    }
  }

  static const _partEnd = '.part';

  /// A file name for [url]. Uploaded files have a random name and never
  /// change, so the address is enough.
  static String nameFor(String url) {
    final name = url.replaceAll(RegExp(r'[^A-Za-z0-9.]+'), '_');
    return name.length <= 120 ? name : name.substring(name.length - 120);
  }

  /// The saved copy of [url], or null when it is not on the phone.
  String? pathFor(String url) {
    final name = nameFor(url);
    return _files.contains(name) ? '${folder.path}/$name' : null;
  }

  /// Every uploaded file the lessons of [level] need. A word that has a
  /// picture inside the app does not need the uploaded one.
  static Set<String> urlsOf(Level level) {
    final out = <String>{};
    void add(String? url) {
      if (url != null && url.startsWith('http')) out.add(url);
    }

    for (final u in level.units) {
      for (final q in u.test) {
        add(q.audioUrl);
      }
      for (final l in u.lessons) {
        for (final q in l.questions) {
          add(q.audioUrl);
        }
        for (final w in l.items) {
          if (pictureFor(w.english) == null) add(w.imageUrl);
          add(w.audioUrl);
          add(w.audioSlowUrl);
          add(w.exampleAudioUrl);
        }
      }
    }
    return out;
  }

  /// Downloads what is missing, one file at a time, and removes files that
  /// no lesson uses any more. With [wifiOnly] nothing is downloaded on
  /// mobile data. Stops at the first network problem; it is tried again the
  /// next time.
  Future<void> fill(Set<String> urls, {required bool wifiOnly}) async {
    if (_busy) return;
    _busy = true;
    try {
      final wanted = {for (final u in urls) nameFor(u)};
      for (final old in _files.difference(wanted).toList()) {
        _files.remove(old);
        try {
          await File('${folder.path}/$old').delete();
        } catch (_) {
          // Already gone: the downloads below must still run.
        }
      }
      for (final url in urls) {
        final name = nameFor(url);
        if (_files.contains(name)) continue;
        if (wifiOnly && await _onMobileData()) return;
        final part = File('${folder.path}/$name$_partEnd');
        try {
          await _dio.download(url, part.path);
        } on DioException catch (e) {
          // This file is gone or refused (404, 403...): go on with the
          // others, or one bad file would block every file after it.
          final code = e.response?.statusCode ?? 0;
          if (code >= 400 && code < 500) continue;
          rethrow;
        }
        await part.rename('${folder.path}/$name');
        _files.add(name);
      }
    } catch (_) {
      // Offline or no space: the rest comes another time.
    } finally {
      _busy = false;
    }
  }

  static Future<bool> _phoneOnMobileData() async {
    final now = await Connectivity().checkConnectivity();
    return !now.contains(ConnectivityResult.wifi) &&
        !now.contains(ConnectivityResult.ethernet);
  }
}

/// Set in main(). Null in tests: files are used straight from the web.
final mediaCacheProvider = Provider<MediaCache?>((ref) => null);
