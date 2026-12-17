import 'package:daymark/location/geo_sink.dart';

class FakeGeoSink implements GeoSink {
  /// Thrown from [ingest] when set.
  Object? failWith;
  int rejected = 0;
  final received = <Map<String, Object?>>[];

  @override
  Future<GeoIngestResult> ingest(
    String subjectId,
    List<Map<String, Object?>> points,
  ) async {
    final f = failWith;
    if (f != null) throw f;
    received.addAll(points);
    return GeoIngestResult(
      accepted: points.length - rejected,
      rejected: rejected,
    );
  }
}
