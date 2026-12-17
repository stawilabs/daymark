/// One reading from the device's positioning, before it is queued.
class GeoFix {
  const GeoFix({
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.at,
    this.altitude,
    this.speed,
    this.bearing,
  });

  final double lat;
  final double lng;
  final double accuracy;
  final double? altitude;
  final double? speed;
  final double? bearing;
  final DateTime at;

  /// The outbox payload for the geolocation service.
  Map<String, Object?> toPoint({
    required String deviceId,
    required String entryId,
    required String trackId,
  }) => {
    'timestamp': at.toUtc().toIso8601String(),
    'latitude': lat,
    'longitude': lng,
    'accuracy': accuracy,
    'altitude': altitude,
    'speed': speed,
    'bearing': bearing,
    'device_id': deviceId,
    'extra': {'app': 'daymark', 'entry_id': entryId, 'track_id': trackId},
  };
}
