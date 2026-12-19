import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'geo_fix.dart';
import 'location_capture.dart';
import 'place.dart';

/// Foreground positioning only; background location is never requested.
class GeolocatorSource implements LocationSource {
  @override
  Future<bool> hasPermission() async {
    final p = await Geolocator.checkPermission();
    final granted =
        p == LocationPermission.whileInUse || p == LocationPermission.always;
    return granted && await Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<bool> requestPermission() async {
    final p = await Geolocator.requestPermission();
    return p == LocationPermission.whileInUse || p == LocationPermission.always;
  }

  @override
  Future<GeoFix?> lastKnown() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : _fix(p);
    } catch (e) {
      debugPrint('Last known position failed: $e');
      return null;
    }
  }

  @override
  Future<GeoFix?> current(Duration timeout) async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: timeout,
        ),
      );
      return _fix(p);
    } catch (e) {
      debugPrint('Current position failed: $e');
      return null;
    }
  }

  static GeoFix _fix(Position p) => GeoFix(
    lat: p.latitude,
    lng: p.longitude,
    accuracy: p.accuracy,
    altitude: p.altitude,
    speed: p.speed,
    bearing: p.heading,
    at: p.timestamp,
  );
}

class GeocodingResolver implements PlaceResolver {
  @override
  Future<Place?> resolve(double lat, double lng) async {
    final marks = await Geocoding().placemarkFromCoordinates(lat, lng);
    if (marks.isEmpty) return null;
    final m = marks.first;
    String? clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();
    final town =
        clean(m.locality) ??
        clean(m.subAdministrativeArea) ??
        clean(m.administrativeArea);
    final country = clean(m.isoCountryCode)?.toUpperCase();
    if (town == null && country == null) return null;
    return Place(countryCode: country, town: town);
  }
}
