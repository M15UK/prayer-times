/// Finds out, at most once a day, whether a newer version of the app is out.
/// The app is shared as a file from GitHub, so no store updates it.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:developer' show log;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prayer_times/data/http_get.dart';

/// GitHub's record of our newest release, whose tag is its version: "v1.1.0".
const latestReleaseUrl =
    'https://api.github.com/repos/M15UK/prayer-times/releases/latest';

/// The newest release's app. Every release must name its file this.
const _downloadUrl =
    'https://github.com/M15UK/prayer-times/releases/latest/download/PrayerTimes.apk';

/// The app's own Android code for everyday tasks (MainActivity.kt).
const _channel = MethodChannel('com.mesharialsadoun.prayer_times/app');

/// The version on this phone ("1.0.0"), or null if it can't be told.
// shortcut: Android only; iOS will be updated by the App Store.
Future<String?> installedVersion() async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    return await _channel.invokeMethod<String>('version');
  } on PlatformException catch (error, stack) {
    log('Reading the version failed', error: error, stackTrace: stack);
    return null;
  }
}

/// Downloads the newest version in the phone's browser.
Future<void> openDownload() async {
  try {
    await _channel.invokeMethod<void>('open', _downloadUrl);
  } on PlatformException catch (error, stack) {
    // No browser: the reminder comes back tomorrow.
    log('Opening the download failed', error: error, stackTrace: stack);
  }
}

/// True if [tag] ("v1.10.0") is a later version than [than] ("1.9.3").
/// Anything that is not three numbers is never newer.
bool isNewer(String tag, {required String than}) {
  final (next, current) = (_numbersIn(tag), _numbersIn(than));
  if (next == null || current == null) return false;
  for (var i = 0; i < next.length; i++) {
    if (next[i] != current[i]) return next[i] > current[i];
  }
  return false;
}

final _version = RegExp(r'^v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})$');

List<int>? _numbersIn(String version) => _version
    .firstMatch(version)
    ?.groups([1, 2, 3])
    .nonNulls
    .map(int.parse)
    .toList();

/// Whether to tell the user about a newer version now.
class UpdateCheck {
  UpdateCheck(
    this._storage, {
    this.installed = installedVersion,
    this.fetch = httpGet,
    this.now = DateTime.now,
  });

  final SharedPreferences _storage;
  final Future<String?> Function() installed;

  /// Downloads a URL. Tests pass a fake instead of using the internet.
  final Future<HttpResult> Function(Uri url) fetch;
  final DateTime Function() now;

  /// The day already dealt with. Never rename it.
  static const _key = 'updateCheckedOn';

  String get _today => now().toIso8601String().substring(0, 10);

  /// True if a newer version is out and the user has not been [told] today.
  /// Offline, or when GitHub doesn't answer, it tries again next time.
  Future<bool> isDue() async {
    if (_storage.getString(_key) == _today) return false;
    final current = await installed();
    if (current == null) return false;
    final newest = await _newestTag();
    if (newest == null) return false;
    if (isNewer(newest, than: current)) return true;
    told(); // Up to date: nothing more to ask today.
    return false;
  }

  /// Nothing more to say until tomorrow.
  void told() => unawaited(_storage.setString(_key, _today));

  Future<String?> _newestTag() async {
    try {
      final (:status, :body) = await fetch(Uri.parse(latestReleaseUrl));
      if (status != HttpStatus.ok) throw HttpException('HTTP $status');
      if (jsonDecode(body) case {'tag_name': final String tag}) return tag;
      throw const FormatException('Not a release');
    } on IOException catch (error) {
      log('Looking for an update failed: $error');
    } on TimeoutException catch (error) {
      log('Looking for an update failed: $error');
    } on FormatException catch (error) {
      log('Looking for an update failed: $error');
    }
    return null;
  }
}
