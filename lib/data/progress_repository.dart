import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/rules.dart';
import 'progress.dart';

/// Reads the raw values saved by the 2012 version of the game.
typedef LegacyReader = Future<Map<String, Object?>> Function();

/// Stores progress on the device, importing saves from version 1.x once.
class ProgressRepository {
  ProgressRepository._(this._prefs, this._progress);

  static const _tenKey = 'progress.ten';
  static const _hundredKey = 'progress.hundred';
  static const _ratingKey = 'rating.dismissed';
  static const _importedKey = 'legacy.imported';
  static const _channel = MethodChannel('it.scognito.scogger/legacy');

  final SharedPreferences _prefs;
  final _changes = StreamController<Progress>.broadcast();
  Progress _progress;

  static Future<ProgressRepository> load({
    LegacyReader readLegacy = _readLegacyFromPlatform,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_importedKey) ?? false)) {
      await _importLegacy(prefs, readLegacy);
    }
    return ProgressRepository._(
      prefs,
      Progress(
        ten: _decode(prefs.getString(_tenKey), tenRunLength, hundredLength - 1),
        hundred: _decode(prefs.getString(_hundredKey), hundredLength, 3),
      ),
    );
  }

  Progress get progress => _progress;
  Stream<Progress> get changes => _changes.stream;

  Future<void> save(Progress progress) async {
    if (progress == _progress) return;
    _progress = progress;
    _changes.add(progress);
    await _prefs.setString(_tenKey, progress.ten.join('|'));
    await _prefs.setString(_hundredKey, progress.hundred.join('|'));
  }

  bool get ratingDismissed => _prefs.getBool(_ratingKey) ?? false;

  Future<void> dismissRating() => _prefs.setBool(_ratingKey, true);

  static Future<Map<String, Object?>> _readLegacyFromPlatform() async =>
      await _channel.invokeMapMethod<String, Object?>('read') ?? const {};

  static Future<void> _importLegacy(
    SharedPreferences prefs,
    LegacyReader readLegacy,
  ) async {
    final Map<String, Object?> old;
    try {
      old = await readLegacy();
    } on PlatformException {
      return; // Not marked as imported, so the next launch tries again.
    } on MissingPluginException {
      return; // Platform without a 1.x version.
    }

    if (old['keyLevel10'] case final String ten) {
      await prefs.setString(_tenKey, ten);
    }
    if (old['keyLevel100s'] case final String hundred) {
      await prefs.setString(_hundredKey, hundred);
    } else if (old['keyLevel100'] case final int completed) {
      // Version 1.0 only stored how many levels were completed.
      await prefs.setString(
        _hundredKey,
        [for (var i = 0; i < hundredLength; i++) i < completed ? 1 : notPlayed]
            .join('|'),
      );
    }
    if (old.containsKey('voted')) await prefs.setBool(_ratingKey, true);
    await prefs.setBool(_importedKey, true);
  }

  /// Parses values separated by `|`. A malformed save counts as empty.
  static List<int> _decode(String? raw, int length, int max) {
    final empty = List.filled(length, notPlayed);
    if (raw == null) return empty;
    final parts = raw.split('|');
    if (parts.last.isEmpty) parts.removeLast(); // 1.x wrote a trailing `|`.
    final values = parts.map(int.tryParse).nonNulls.toList();
    final valid =
        parts.length == length &&
        values.length == length &&
        values.every((v) => v >= notPlayed && v <= max);
    return valid ? values : empty;
  }
}
