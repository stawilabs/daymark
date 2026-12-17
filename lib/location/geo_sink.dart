import 'package:antinvestor_api_geolocation/antinvestor_api_geolocation.dart'
    as pb;
import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';

import '../core/env.dart';
import '../core/runtime_transport.dart';

class GeoIngestResult {
  const GeoIngestResult({required this.accepted, required this.rejected});

  final int accepted;
  final int rejected;
}

/// Where location points are sent.
abstract class GeoSink {
  Future<GeoIngestResult> ingest(
    String subjectId,
    List<Map<String, Object?>> points,
  );
}

/// The Antinvestor geolocation service.
class GeolocationGeoSink implements GeoSink {
  GeolocationGeoSink(AuthRuntime runtime)
    : _client = pb.GeolocationServiceClient(
        RuntimeTransport(
          runtime: runtime,
          baseUrl: Uri.parse(Env.geolocationUrl),
        ),
      );

  final pb.GeolocationServiceClient _client;

  @override
  Future<GeoIngestResult> ingest(
    String subjectId,
    List<Map<String, Object?>> points,
  ) async {
    final res = await _client.ingestLocations(
      pb.IngestLocationsRequest(
        subjectId: subjectId,
        points: points.map(_input),
      ),
    );
    return GeoIngestResult(accepted: res.accepted, rejected: res.rejected);
  }

  static pb.LocationPointInput _input(Map<String, Object?> p) {
    final extra = pb.Struct();
    final raw = p['extra'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is String) {
          extra.fields['$k'] = pb.Value()..stringValue = v;
        }
      });
    }
    final at = DateTime.parse(p['timestamp'] as String).toUtc();
    return pb.LocationPointInput(
      timestamp: pb.Timestamp.fromDateTime(at),
      latitude: (p['latitude'] as num).toDouble(),
      longitude: (p['longitude'] as num).toDouble(),
      accuracy: (p['accuracy'] as num).toDouble(),
      altitude: (p['altitude'] as num?)?.toDouble(),
      speed: (p['speed'] as num?)?.toDouble(),
      bearing: (p['bearing'] as num?)?.toDouble(),
      source: pb.LocationSource.LOCATION_SOURCE_GPS,
      extra: extra,
      deviceId: p['device_id'] as String,
    );
  }
}
