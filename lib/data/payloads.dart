import 'package:drift/drift.dart';

import '../domain/track_types.dart';
import '../location/place.dart';
import 'database.dart';

/// Rows keyed by server column name (snake_case), with UTC ISO-8601 times.
abstract final class Payloads {
  static String? _ts(DateTime? t) => t?.toUtc().toIso8601String();
  static DateTime? _parse(Object? v) =>
      v == null ? null : DateTime.parse(v as String);

  static Map<String, Object?> track(Track t) => {
    'id': t.id,
    'name': t.name,
    'description': t.description,
    'value_type': t.valueType.code,
    'unit': t.unit,
    'frequency': t.frequency.code,
    'visibility': t.visibility.code,
    'aggregation': t.aggregation.code,
    'activity_id': t.activityId,
    'in_rankings': t.inRankings,
    'version': t.version,
    'created_at': _ts(t.createdAt),
    'updated_at': _ts(t.updatedAt),
    'deleted_at': _ts(t.deletedAt),
  };

  static Map<String, Object?> entry(Entry e) => {
    'id': e.id,
    'track_id': e.trackId,
    'value': e.value,
    'note': e.note,
    'recorded_at': _ts(e.recordedAt),
    'revision': e.revision,
    'created_at': _ts(e.createdAt),
    'updated_at': _ts(e.updatedAt),
    'deleted_at': _ts(e.deletedAt),
  };

  static Map<String, Object?> profile(Person p, {bool? inRankings}) => {
    'id': p.id,
    'username': p.username,
    'display_name': p.displayName,
    'avatar_url': p.avatarUrl,
    if (inRankings != null) 'in_rankings': inRankings,
  };

  static Map<String, Object?> invitation(Invitation i, String invitedBy) => {
    'id': i.id,
    'track_id': i.trackId,
    'invited_by': invitedBy,
    'invite_code': i.inviteCode,
    'role': i.role.code,
    'expires_at': _ts(i.expiresAt),
  };

  static TracksCompanion trackFromServer(Map<String, dynamic> j) =>
      TracksCompanion.insert(
        id: j['id'] as String,
        ownerId: j['owner_id'] as String,
        name: j['name'] as String,
        description: Value((j['description'] as String?) ?? ''),
        valueType: ValueType.fromCode(j['value_type'] as String),
        unit: Value((j['unit'] as String?) ?? ''),
        frequency: Frequency.fromCode(j['frequency'] as String),
        visibility: TrackVisibility.fromCode(j['visibility'] as String),
        aggregation: Aggregation.fromCode(j['aggregation'] as String),
        activityId: Value(j['activity_id'] as String?),
        inRankings: Value(j['in_rankings'] as bool? ?? true),
        version: Value(j['version'] as int),
        createdAt: _parse(j['created_at'])!,
        updatedAt: _parse(j['updated_at'])!,
        deletedAt: Value(_parse(j['deleted_at'])),
        dirty: const Value(false),
      );

  static EntriesCompanion entryFromServer(Map<String, dynamic> j) =>
      EntriesCompanion.insert(
        id: j['id'] as String,
        trackId: j['track_id'] as String,
        recordedBy: j['recorded_by'] as String,
        value: (j['value'] as num).toDouble(),
        note: Value(j['note'] as String?),
        recordedAt: _parse(j['recorded_at'])!,
        revision: Value(j['revision'] as int),
        createdAt: _parse(j['created_at'])!,
        updatedAt: _parse(j['updated_at'])!,
        deletedAt: Value(_parse(j['deleted_at'])),
        dirty: const Value(false),
      );

  static Map<String, Object?> entryPlace(
    String entryId,
    Place p,
    DateTime capturedAt,
  ) => {
    'entry_id': entryId,
    'country_code': p.countryCode,
    'town': p.town,
    'captured_at': _ts(capturedAt),
  };

  static ActivitiesCompanion activityFromServer(Map<String, dynamic> j) =>
      ActivitiesCompanion.insert(
        id: j['id'] as String,
        name: j['name'] as String,
        nameKey: j['name_key'] as String,
        valueType: j['value_type'] as String,
        unit: Value((j['unit'] as String?) ?? ''),
        aggregations: (j['aggregations'] as List).cast<String>().join(','),
        better: Value((j['better'] as String?) ?? 'higher'),
        status: Value((j['status'] as String?) ?? 'community'),
        mergedInto: Value(j['merged_into'] as String?),
        createdAt: _parse(j['created_at'])!,
      );

  /// The place columns of an entry, from a server `entry_places` row.
  static EntriesCompanion placeFromServer(Map<String, dynamic> j) =>
      EntriesCompanion(
        placeTown: Value(j['town'] as String?),
        placeCountry: Value(j['country_code'] as String?),
      );

  static MembersCompanion memberFromServer(Map<String, dynamic> j) =>
      MembersCompanion.insert(
        trackId: j['track_id'] as String,
        userId: j['user_id'] as String,
        role: MemberRole.fromCode(j['role'] as String),
        notificationEnabled: Value(j['notification_enabled'] as bool? ?? true),
        createdAt: _parse(j['created_at'])!,
        deletedAt: Value(_parse(j['deleted_at'])),
        dirty: const Value(false),
      );

  static ProfilesCompanion profileFromServer(Map<String, dynamic> j) =>
      ProfilesCompanion.insert(
        id: j['id'] as String,
        username: Value(j['username'] as String?),
        displayName: Value(j['display_name'] as String?),
        avatarUrl: Value(j['avatar_url'] as String?),
      );
}
