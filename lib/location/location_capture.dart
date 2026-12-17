import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/database.dart';
import '../data/track_repository.dart';
import 'geo_fix.dart';
import 'place.dart';

/// Device positioning.
abstract class LocationSource {
  Future<bool> hasPermission();
  Future<bool> requestPermission();
  Future<GeoFix?> lastKnown();
  Future<GeoFix?> current(Duration timeout);
}

/// Turns coordinates into a coarse place.
abstract class PlaceResolver {
  Future<Place?> resolve(double lat, double lng);
}

enum LocationSetting { undecided, on, off }

/// Records where entries are made. Strictly best effort: it never throws
/// and callers must not wait on it.
class LocationCapture {
  LocationCapture({
    required this.db,
    required this.repo,
    required this.source,
    required this.resolver,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const settingKey = 'location_enabled';
  static const _maxEntryAge = Duration(hours: 1);
  static const _maxFixAge = Duration(minutes: 2);
  static const _maxFixAccuracy = 500.0;

  final AppDatabase db;
  final TrackRepository repo;
  final LocationSource source;
  final PlaceResolver resolver;
  final DateTime Function() _clock;

  Future<LocationSetting> setting() async {
    final raw = await db.readValue(settingKey);
    return LocationSetting.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => LocationSetting.undecided,
    );
  }

  Future<void> setSetting(LocationSetting s) =>
      db.writeValue(settingKey, s.name);

  /// Asks the system for permission. Never throws; false on any error.
  Future<bool> requestPermission() async {
    try {
      return await source.requestPermission();
    } catch (err) {
      debugPrint('Location permission request failed: $err');
      return false;
    }
  }

  Future<void> captureFor(Entry e) async {
    try {
      if (await setting() != LocationSetting.on) return;
      final now = _clock();
      if (now.difference(e.recordedAt).abs() > _maxEntryAge) return;
      // Permission can be revoked in system settings while the setting
      // stays on.
      if (!await source.hasPermission()) return;

      final fix = await _fix(now);
      if (fix == null) return;

      Place? place;
      try {
        place = await resolver
            .resolve(fix.lat, fix.lng)
            .timeout(const Duration(seconds: 10));
      } catch (err) {
        debugPrint('Place lookup failed: $err');
      }
      await repo.attachPlace(e.id, place, fix);
    } catch (err) {
      debugPrint('Location capture failed: $err');
    }
  }

  Future<GeoFix?> _fix(DateTime now) async {
    final last = await source.lastKnown();
    if (last != null &&
        now.difference(last.at) < _maxFixAge &&
        last.accuracy <= _maxFixAccuracy) {
      return last;
    }
    return source.current(const Duration(seconds: 15));
  }
}
