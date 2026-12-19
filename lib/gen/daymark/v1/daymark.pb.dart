// This is a generated file - do not edit.
//
// Generated from daymark/v1/daymark.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart'
    as $0;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// Attached to every error the service decided on purpose. A client may treat
/// an error as final only when this detail is present: a proxy can answer with
/// the same status code while the service is unreachable.
class ErrorInfo extends $pb.GeneratedMessage {
  factory ErrorInfo({
    $core.String? reason,
  }) {
    final result = ErrorInfo._();
    if (reason != null) result.reason = reason;
    return result;
  }

  ErrorInfo._();

  factory ErrorInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ErrorInfo()..mergeFromBuffer(data, registry);
  factory ErrorInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ErrorInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ErrorInfo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: ErrorInfo.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ErrorInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ErrorInfo copyWith(void Function(ErrorInfo) updates) =>
      super.copyWith((message) => updates(message as ErrorInfo)) as ErrorInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ErrorInfo() / ErrorInfo.new instead')
  static ErrorInfo create() => ErrorInfo._();
  static $pb.GeneratedMessage $_createMessage() => ErrorInfo._();
  @$core.override
  ErrorInfo createEmptyInstance() => ErrorInfo._();
  @$core.pragma('dart2js:noInline')
  static ErrorInfo getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ErrorInfo>(ErrorInfo.$_createMessage);
  static ErrorInfo? _defaultInstance;

  /// The Postgres SQLSTATE behind the decision, such as 42501.
  @$pb.TagNumber(1)
  $core.String get reason => $_getSZ(0);
  @$pb.TagNumber(1)
  set reason($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasReason() => $_has(0);
  @$pb.TagNumber(1)
  void clearReason() => $_clearField(1);
}

class Profile extends $pb.GeneratedMessage {
  factory Profile({
    $core.String? id,
    $core.String? username,
    $core.String? displayName,
    $core.String? avatarUrl,
    $core.bool? inRankings,
  }) {
    final result = Profile._();
    if (id != null) result.id = id;
    if (username != null) result.username = username;
    if (displayName != null) result.displayName = displayName;
    if (avatarUrl != null) result.avatarUrl = avatarUrl;
    if (inRankings != null) result.inRankings = inRankings;
    return result;
  }

  Profile._();

  factory Profile.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Profile()..mergeFromBuffer(data, registry);
  factory Profile.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Profile()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Profile',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: Profile.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'username')
    ..aOS(3, _omitFieldNames ? '' : 'displayName')
    ..aOS(4, _omitFieldNames ? '' : 'avatarUrl')
    ..aOB(5, _omitFieldNames ? '' : 'inRankings')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Profile clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Profile copyWith(void Function(Profile) updates) =>
      super.copyWith((message) => updates(message as Profile)) as Profile;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Profile() / Profile.new instead')
  static Profile create() => Profile._();
  static $pb.GeneratedMessage $_createMessage() => Profile._();
  @$core.override
  Profile createEmptyInstance() => Profile._();
  @$core.pragma('dart2js:noInline')
  static Profile getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Profile>(Profile.$_createMessage);
  static Profile? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get username => $_getSZ(1);
  @$pb.TagNumber(2)
  set username($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUsername() => $_has(1);
  @$pb.TagNumber(2)
  void clearUsername() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get displayName => $_getSZ(2);
  @$pb.TagNumber(3)
  set displayName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDisplayName() => $_has(2);
  @$pb.TagNumber(3)
  void clearDisplayName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get avatarUrl => $_getSZ(3);
  @$pb.TagNumber(4)
  set avatarUrl($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAvatarUrl() => $_has(3);
  @$pb.TagNumber(4)
  void clearAvatarUrl() => $_clearField(4);

  /// On writes, unset leaves the stored consent unchanged.
  @$pb.TagNumber(5)
  $core.bool get inRankings => $_getBF(4);
  @$pb.TagNumber(5)
  set inRankings($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasInRankings() => $_has(4);
  @$pb.TagNumber(5)
  void clearInRankings() => $_clearField(5);
}

class Track extends $pb.GeneratedMessage {
  factory Track({
    $core.String? id,
    $core.String? ownerId,
    $core.String? name,
    $core.String? description,
    $core.String? valueType,
    $core.String? unit,
    $core.String? frequency,
    $core.String? visibility,
    $core.String? aggregation,
    $core.int? version,
    $0.Timestamp? createdAt,
    $0.Timestamp? updatedAt,
    $0.Timestamp? deletedAt,
    $core.String? activityId,
    $core.bool? inRankings,
  }) {
    final result = Track._();
    if (id != null) result.id = id;
    if (ownerId != null) result.ownerId = ownerId;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (valueType != null) result.valueType = valueType;
    if (unit != null) result.unit = unit;
    if (frequency != null) result.frequency = frequency;
    if (visibility != null) result.visibility = visibility;
    if (aggregation != null) result.aggregation = aggregation;
    if (version != null) result.version = version;
    if (createdAt != null) result.createdAt = createdAt;
    if (updatedAt != null) result.updatedAt = updatedAt;
    if (deletedAt != null) result.deletedAt = deletedAt;
    if (activityId != null) result.activityId = activityId;
    if (inRankings != null) result.inRankings = inRankings;
    return result;
  }

  Track._();

  factory Track.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Track()..mergeFromBuffer(data, registry);
  factory Track.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Track()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Track',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: Track.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'ownerId')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'description')
    ..aOS(5, _omitFieldNames ? '' : 'valueType')
    ..aOS(6, _omitFieldNames ? '' : 'unit')
    ..aOS(7, _omitFieldNames ? '' : 'frequency')
    ..aOS(8, _omitFieldNames ? '' : 'visibility')
    ..aOS(9, _omitFieldNames ? '' : 'aggregation')
    ..aI(10, _omitFieldNames ? '' : 'version')
    ..aOM<$0.Timestamp>(11, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(12, _omitFieldNames ? '' : 'updatedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(13, _omitFieldNames ? '' : 'deletedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOS(14, _omitFieldNames ? '' : 'activityId')
    ..aOB(15, _omitFieldNames ? '' : 'inRankings')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Track clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Track copyWith(void Function(Track) updates) =>
      super.copyWith((message) => updates(message as Track)) as Track;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Track() / Track.new instead')
  static Track create() => Track._();
  static $pb.GeneratedMessage $_createMessage() => Track._();
  @$core.override
  Track createEmptyInstance() => Track._();
  @$core.pragma('dart2js:noInline')
  static Track getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Track>(Track.$_createMessage);
  static Track? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  /// Set by the server.
  @$pb.TagNumber(2)
  $core.String get ownerId => $_getSZ(1);
  @$pb.TagNumber(2)
  set ownerId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwnerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwnerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get description => $_getSZ(3);
  @$pb.TagNumber(4)
  set description($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDescription() => $_has(3);
  @$pb.TagNumber(4)
  void clearDescription() => $_clearField(4);

  /// number, boolean or duration (seconds).
  @$pb.TagNumber(5)
  $core.String get valueType => $_getSZ(4);
  @$pb.TagNumber(5)
  set valueType($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasValueType() => $_has(4);
  @$pb.TagNumber(5)
  void clearValueType() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get unit => $_getSZ(5);
  @$pb.TagNumber(6)
  set unit($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUnit() => $_has(5);
  @$pb.TagNumber(6)
  void clearUnit() => $_clearField(6);

  /// daily, weekly or monthly.
  @$pb.TagNumber(7)
  $core.String get frequency => $_getSZ(6);
  @$pb.TagNumber(7)
  set frequency($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasFrequency() => $_has(6);
  @$pb.TagNumber(7)
  void clearFrequency() => $_clearField(7);

  /// personal, shared or public.
  @$pb.TagNumber(8)
  $core.String get visibility => $_getSZ(7);
  @$pb.TagNumber(8)
  set visibility($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasVisibility() => $_has(7);
  @$pb.TagNumber(8)
  void clearVisibility() => $_clearField(8);

  /// sum, average, last, min, max or count.
  @$pb.TagNumber(9)
  $core.String get aggregation => $_getSZ(8);
  @$pb.TagNumber(9)
  set aggregation($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasAggregation() => $_has(8);
  @$pb.TagNumber(9)
  void clearAggregation() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.int get version => $_getIZ(9);
  @$pb.TagNumber(10)
  set version($core.int value) => $_setSignedInt32(9, value);
  @$pb.TagNumber(10)
  $core.bool hasVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $0.Timestamp get createdAt => $_getN(10);
  @$pb.TagNumber(11)
  set createdAt($0.Timestamp value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasCreatedAt() => $_has(10);
  @$pb.TagNumber(11)
  void clearCreatedAt() => $_clearField(11);
  @$pb.TagNumber(11)
  $0.Timestamp ensureCreatedAt() => $_ensure(10);

  @$pb.TagNumber(12)
  $0.Timestamp get updatedAt => $_getN(11);
  @$pb.TagNumber(12)
  set updatedAt($0.Timestamp value) => $_setField(12, value);
  @$pb.TagNumber(12)
  $core.bool hasUpdatedAt() => $_has(11);
  @$pb.TagNumber(12)
  void clearUpdatedAt() => $_clearField(12);
  @$pb.TagNumber(12)
  $0.Timestamp ensureUpdatedAt() => $_ensure(11);

  @$pb.TagNumber(13)
  $0.Timestamp get deletedAt => $_getN(12);
  @$pb.TagNumber(13)
  set deletedAt($0.Timestamp value) => $_setField(13, value);
  @$pb.TagNumber(13)
  $core.bool hasDeletedAt() => $_has(12);
  @$pb.TagNumber(13)
  void clearDeletedAt() => $_clearField(13);
  @$pb.TagNumber(13)
  $0.Timestamp ensureDeletedAt() => $_ensure(12);

  @$pb.TagNumber(14)
  $core.String get activityId => $_getSZ(13);
  @$pb.TagNumber(14)
  set activityId($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasActivityId() => $_has(13);
  @$pb.TagNumber(14)
  void clearActivityId() => $_clearField(14);

  /// On writes, unset means true.
  @$pb.TagNumber(15)
  $core.bool get inRankings => $_getBF(14);
  @$pb.TagNumber(15)
  set inRankings($core.bool value) => $_setBool(14, value);
  @$pb.TagNumber(15)
  $core.bool hasInRankings() => $_has(14);
  @$pb.TagNumber(15)
  void clearInRankings() => $_clearField(15);
}

class Entry extends $pb.GeneratedMessage {
  factory Entry({
    $core.String? id,
    $core.String? trackId,
    $core.String? recordedBy,
    $core.double? value,
    $core.String? note,
    $0.Timestamp? recordedAt,
    $core.int? revision,
    $0.Timestamp? createdAt,
    $0.Timestamp? updatedAt,
    $0.Timestamp? deletedAt,
  }) {
    final result = Entry._();
    if (id != null) result.id = id;
    if (trackId != null) result.trackId = trackId;
    if (recordedBy != null) result.recordedBy = recordedBy;
    if (value != null) result.value = value;
    if (note != null) result.note = note;
    if (recordedAt != null) result.recordedAt = recordedAt;
    if (revision != null) result.revision = revision;
    if (createdAt != null) result.createdAt = createdAt;
    if (updatedAt != null) result.updatedAt = updatedAt;
    if (deletedAt != null) result.deletedAt = deletedAt;
    return result;
  }

  Entry._();

  factory Entry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Entry()..mergeFromBuffer(data, registry);
  factory Entry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Entry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Entry',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: Entry.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'trackId')
    ..aOS(3, _omitFieldNames ? '' : 'recordedBy')
    ..aD(4, _omitFieldNames ? '' : 'value')
    ..aOS(5, _omitFieldNames ? '' : 'note')
    ..aOM<$0.Timestamp>(6, _omitFieldNames ? '' : 'recordedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aI(7, _omitFieldNames ? '' : 'revision')
    ..aOM<$0.Timestamp>(8, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(9, _omitFieldNames ? '' : 'updatedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(10, _omitFieldNames ? '' : 'deletedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Entry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Entry copyWith(void Function(Entry) updates) =>
      super.copyWith((message) => updates(message as Entry)) as Entry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Entry() / Entry.new instead')
  static Entry create() => Entry._();
  static $pb.GeneratedMessage $_createMessage() => Entry._();
  @$core.override
  Entry createEmptyInstance() => Entry._();
  @$core.pragma('dart2js:noInline')
  static Entry getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Entry>(Entry.$_createMessage);
  static Entry? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get trackId => $_getSZ(1);
  @$pb.TagNumber(2)
  set trackId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTrackId() => $_has(1);
  @$pb.TagNumber(2)
  void clearTrackId() => $_clearField(2);

  /// Set by the server.
  @$pb.TagNumber(3)
  $core.String get recordedBy => $_getSZ(2);
  @$pb.TagNumber(3)
  set recordedBy($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRecordedBy() => $_has(2);
  @$pb.TagNumber(3)
  void clearRecordedBy() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.double get value => $_getN(3);
  @$pb.TagNumber(4)
  set value($core.double value) => $_setDouble(3, value);
  @$pb.TagNumber(4)
  $core.bool hasValue() => $_has(3);
  @$pb.TagNumber(4)
  void clearValue() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get note => $_getSZ(4);
  @$pb.TagNumber(5)
  set note($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNote() => $_has(4);
  @$pb.TagNumber(5)
  void clearNote() => $_clearField(5);

  @$pb.TagNumber(6)
  $0.Timestamp get recordedAt => $_getN(5);
  @$pb.TagNumber(6)
  set recordedAt($0.Timestamp value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasRecordedAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearRecordedAt() => $_clearField(6);
  @$pb.TagNumber(6)
  $0.Timestamp ensureRecordedAt() => $_ensure(5);

  @$pb.TagNumber(7)
  $core.int get revision => $_getIZ(6);
  @$pb.TagNumber(7)
  set revision($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRevision() => $_has(6);
  @$pb.TagNumber(7)
  void clearRevision() => $_clearField(7);

  @$pb.TagNumber(8)
  $0.Timestamp get createdAt => $_getN(7);
  @$pb.TagNumber(8)
  set createdAt($0.Timestamp value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasCreatedAt() => $_has(7);
  @$pb.TagNumber(8)
  void clearCreatedAt() => $_clearField(8);
  @$pb.TagNumber(8)
  $0.Timestamp ensureCreatedAt() => $_ensure(7);

  @$pb.TagNumber(9)
  $0.Timestamp get updatedAt => $_getN(8);
  @$pb.TagNumber(9)
  set updatedAt($0.Timestamp value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasUpdatedAt() => $_has(8);
  @$pb.TagNumber(9)
  void clearUpdatedAt() => $_clearField(9);
  @$pb.TagNumber(9)
  $0.Timestamp ensureUpdatedAt() => $_ensure(8);

  @$pb.TagNumber(10)
  $0.Timestamp get deletedAt => $_getN(9);
  @$pb.TagNumber(10)
  set deletedAt($0.Timestamp value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasDeletedAt() => $_has(9);
  @$pb.TagNumber(10)
  void clearDeletedAt() => $_clearField(10);
  @$pb.TagNumber(10)
  $0.Timestamp ensureDeletedAt() => $_ensure(9);
}

class Member extends $pb.GeneratedMessage {
  factory Member({
    $core.String? trackId,
    $core.String? userId,
    $core.String? role,
    $core.bool? notificationEnabled,
    $0.Timestamp? createdAt,
    $0.Timestamp? deletedAt,
  }) {
    final result = Member._();
    if (trackId != null) result.trackId = trackId;
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    if (notificationEnabled != null)
      result.notificationEnabled = notificationEnabled;
    if (createdAt != null) result.createdAt = createdAt;
    if (deletedAt != null) result.deletedAt = deletedAt;
    return result;
  }

  Member._();

  factory Member.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Member()..mergeFromBuffer(data, registry);
  factory Member.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Member()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Member',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: Member.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..aOS(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'role')
    ..aOB(4, _omitFieldNames ? '' : 'notificationEnabled')
    ..aOM<$0.Timestamp>(5, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(6, _omitFieldNames ? '' : 'deletedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Member clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Member copyWith(void Function(Member) updates) =>
      super.copyWith((message) => updates(message as Member)) as Member;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Member() / Member.new instead')
  static Member create() => Member._();
  static $pb.GeneratedMessage $_createMessage() => Member._();
  @$core.override
  Member createEmptyInstance() => Member._();
  @$core.pragma('dart2js:noInline')
  static Member getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Member>(Member.$_createMessage);
  static Member? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get userId => $_getSZ(1);
  @$pb.TagNumber(2)
  set userId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  /// owner, contributor or follower.
  @$pb.TagNumber(3)
  $core.String get role => $_getSZ(2);
  @$pb.TagNumber(3)
  set role($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRole() => $_has(2);
  @$pb.TagNumber(3)
  void clearRole() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get notificationEnabled => $_getBF(3);
  @$pb.TagNumber(4)
  set notificationEnabled($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasNotificationEnabled() => $_has(3);
  @$pb.TagNumber(4)
  void clearNotificationEnabled() => $_clearField(4);

  @$pb.TagNumber(5)
  $0.Timestamp get createdAt => $_getN(4);
  @$pb.TagNumber(5)
  set createdAt($0.Timestamp value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasCreatedAt() => $_has(4);
  @$pb.TagNumber(5)
  void clearCreatedAt() => $_clearField(5);
  @$pb.TagNumber(5)
  $0.Timestamp ensureCreatedAt() => $_ensure(4);

  @$pb.TagNumber(6)
  $0.Timestamp get deletedAt => $_getN(5);
  @$pb.TagNumber(6)
  set deletedAt($0.Timestamp value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasDeletedAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearDeletedAt() => $_clearField(6);
  @$pb.TagNumber(6)
  $0.Timestamp ensureDeletedAt() => $_ensure(5);
}

class Activity extends $pb.GeneratedMessage {
  factory Activity({
    $core.String? id,
    $core.String? name,
    $core.String? nameKey,
    $core.String? valueType,
    $core.String? unit,
    $core.Iterable<$core.String>? aggregations,
    $core.String? better,
    $core.String? status,
    $core.String? mergedInto,
    $0.Timestamp? createdAt,
  }) {
    final result = Activity._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (nameKey != null) result.nameKey = nameKey;
    if (valueType != null) result.valueType = valueType;
    if (unit != null) result.unit = unit;
    if (aggregations != null) result.aggregations.addAll(aggregations);
    if (better != null) result.better = better;
    if (status != null) result.status = status;
    if (mergedInto != null) result.mergedInto = mergedInto;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  Activity._();

  factory Activity.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Activity()..mergeFromBuffer(data, registry);
  factory Activity.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Activity()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Activity',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: Activity.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'nameKey')
    ..aOS(4, _omitFieldNames ? '' : 'valueType')
    ..aOS(5, _omitFieldNames ? '' : 'unit')
    ..pPS(6, _omitFieldNames ? '' : 'aggregations')
    ..aOS(7, _omitFieldNames ? '' : 'better')
    ..aOS(8, _omitFieldNames ? '' : 'status')
    ..aOS(9, _omitFieldNames ? '' : 'mergedInto')
    ..aOM<$0.Timestamp>(10, _omitFieldNames ? '' : 'createdAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Activity clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Activity copyWith(void Function(Activity) updates) =>
      super.copyWith((message) => updates(message as Activity)) as Activity;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Activity() / Activity.new instead')
  static Activity create() => Activity._();
  static $pb.GeneratedMessage $_createMessage() => Activity._();
  @$core.override
  Activity createEmptyInstance() => Activity._();
  @$core.pragma('dart2js:noInline')
  static Activity getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Activity>(Activity.$_createMessage);
  static Activity? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get nameKey => $_getSZ(2);
  @$pb.TagNumber(3)
  set nameKey($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNameKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearNameKey() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get valueType => $_getSZ(3);
  @$pb.TagNumber(4)
  set valueType($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasValueType() => $_has(3);
  @$pb.TagNumber(4)
  void clearValueType() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get unit => $_getSZ(4);
  @$pb.TagNumber(5)
  set unit($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUnit() => $_has(4);
  @$pb.TagNumber(5)
  void clearUnit() => $_clearField(5);

  /// The first one is the default.
  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get aggregations => $_getList(5);

  /// higher, lower or none.
  @$pb.TagNumber(7)
  $core.String get better => $_getSZ(6);
  @$pb.TagNumber(7)
  set better($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasBetter() => $_has(6);
  @$pb.TagNumber(7)
  void clearBetter() => $_clearField(7);

  /// curated or community.
  @$pb.TagNumber(8)
  $core.String get status => $_getSZ(7);
  @$pb.TagNumber(8)
  set status($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasStatus() => $_has(7);
  @$pb.TagNumber(8)
  void clearStatus() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get mergedInto => $_getSZ(8);
  @$pb.TagNumber(9)
  set mergedInto($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasMergedInto() => $_has(8);
  @$pb.TagNumber(9)
  void clearMergedInto() => $_clearField(9);

  @$pb.TagNumber(10)
  $0.Timestamp get createdAt => $_getN(9);
  @$pb.TagNumber(10)
  set createdAt($0.Timestamp value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasCreatedAt() => $_has(9);
  @$pb.TagNumber(10)
  void clearCreatedAt() => $_clearField(10);
  @$pb.TagNumber(10)
  $0.Timestamp ensureCreatedAt() => $_ensure(9);
}

class EntryPlace extends $pb.GeneratedMessage {
  factory EntryPlace({
    $core.String? entryId,
    $core.String? profileId,
    $core.String? countryCode,
    $core.String? town,
    $0.Timestamp? capturedAt,
  }) {
    final result = EntryPlace._();
    if (entryId != null) result.entryId = entryId;
    if (profileId != null) result.profileId = profileId;
    if (countryCode != null) result.countryCode = countryCode;
    if (town != null) result.town = town;
    if (capturedAt != null) result.capturedAt = capturedAt;
    return result;
  }

  EntryPlace._();

  factory EntryPlace.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EntryPlace()..mergeFromBuffer(data, registry);
  factory EntryPlace.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      EntryPlace()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EntryPlace',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: EntryPlace.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'entryId')
    ..aOS(2, _omitFieldNames ? '' : 'profileId')
    ..aOS(3, _omitFieldNames ? '' : 'countryCode')
    ..aOS(4, _omitFieldNames ? '' : 'town')
    ..aOM<$0.Timestamp>(5, _omitFieldNames ? '' : 'capturedAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EntryPlace clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EntryPlace copyWith(void Function(EntryPlace) updates) =>
      super.copyWith((message) => updates(message as EntryPlace)) as EntryPlace;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use EntryPlace() / EntryPlace.new instead')
  static EntryPlace create() => EntryPlace._();
  static $pb.GeneratedMessage $_createMessage() => EntryPlace._();
  @$core.override
  EntryPlace createEmptyInstance() => EntryPlace._();
  @$core.pragma('dart2js:noInline')
  static EntryPlace getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EntryPlace>(EntryPlace.$_createMessage);
  static EntryPlace? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get entryId => $_getSZ(0);
  @$pb.TagNumber(1)
  set entryId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEntryId() => $_has(0);
  @$pb.TagNumber(1)
  void clearEntryId() => $_clearField(1);

  /// Set by the server.
  @$pb.TagNumber(2)
  $core.String get profileId => $_getSZ(1);
  @$pb.TagNumber(2)
  set profileId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProfileId() => $_has(1);
  @$pb.TagNumber(2)
  void clearProfileId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get countryCode => $_getSZ(2);
  @$pb.TagNumber(3)
  set countryCode($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCountryCode() => $_has(2);
  @$pb.TagNumber(3)
  void clearCountryCode() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get town => $_getSZ(3);
  @$pb.TagNumber(4)
  set town($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTown() => $_has(3);
  @$pb.TagNumber(4)
  void clearTown() => $_clearField(4);

  @$pb.TagNumber(5)
  $0.Timestamp get capturedAt => $_getN(4);
  @$pb.TagNumber(5)
  set capturedAt($0.Timestamp value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasCapturedAt() => $_has(4);
  @$pb.TagNumber(5)
  void clearCapturedAt() => $_clearField(5);
  @$pb.TagNumber(5)
  $0.Timestamp ensureCapturedAt() => $_ensure(4);
}

class DiscoveredTrack extends $pb.GeneratedMessage {
  factory DiscoveredTrack({
    $core.String? id,
    $core.String? ownerId,
    $core.String? ownerName,
    $core.String? ownerUsername,
    $core.String? name,
    $core.String? description,
    $core.String? valueType,
    $core.String? unit,
    $core.String? frequency,
    $core.String? aggregation,
    $core.int? followerCount,
    $0.Timestamp? lastEntryAt,
  }) {
    final result = DiscoveredTrack._();
    if (id != null) result.id = id;
    if (ownerId != null) result.ownerId = ownerId;
    if (ownerName != null) result.ownerName = ownerName;
    if (ownerUsername != null) result.ownerUsername = ownerUsername;
    if (name != null) result.name = name;
    if (description != null) result.description = description;
    if (valueType != null) result.valueType = valueType;
    if (unit != null) result.unit = unit;
    if (frequency != null) result.frequency = frequency;
    if (aggregation != null) result.aggregation = aggregation;
    if (followerCount != null) result.followerCount = followerCount;
    if (lastEntryAt != null) result.lastEntryAt = lastEntryAt;
    return result;
  }

  DiscoveredTrack._();

  factory DiscoveredTrack.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DiscoveredTrack()..mergeFromBuffer(data, registry);
  factory DiscoveredTrack.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DiscoveredTrack()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DiscoveredTrack',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DiscoveredTrack.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'ownerId')
    ..aOS(3, _omitFieldNames ? '' : 'ownerName')
    ..aOS(4, _omitFieldNames ? '' : 'ownerUsername')
    ..aOS(5, _omitFieldNames ? '' : 'name')
    ..aOS(6, _omitFieldNames ? '' : 'description')
    ..aOS(7, _omitFieldNames ? '' : 'valueType')
    ..aOS(8, _omitFieldNames ? '' : 'unit')
    ..aOS(9, _omitFieldNames ? '' : 'frequency')
    ..aOS(10, _omitFieldNames ? '' : 'aggregation')
    ..aI(11, _omitFieldNames ? '' : 'followerCount')
    ..aOM<$0.Timestamp>(12, _omitFieldNames ? '' : 'lastEntryAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DiscoveredTrack clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DiscoveredTrack copyWith(void Function(DiscoveredTrack) updates) =>
      super.copyWith((message) => updates(message as DiscoveredTrack))
          as DiscoveredTrack;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DiscoveredTrack() / DiscoveredTrack.new instead')
  static DiscoveredTrack create() => DiscoveredTrack._();
  static $pb.GeneratedMessage $_createMessage() => DiscoveredTrack._();
  @$core.override
  DiscoveredTrack createEmptyInstance() => DiscoveredTrack._();
  @$core.pragma('dart2js:noInline')
  static DiscoveredTrack getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DiscoveredTrack>(
          DiscoveredTrack.$_createMessage);
  static DiscoveredTrack? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get ownerId => $_getSZ(1);
  @$pb.TagNumber(2)
  set ownerId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOwnerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearOwnerId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get ownerName => $_getSZ(2);
  @$pb.TagNumber(3)
  set ownerName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOwnerName() => $_has(2);
  @$pb.TagNumber(3)
  void clearOwnerName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get ownerUsername => $_getSZ(3);
  @$pb.TagNumber(4)
  set ownerUsername($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOwnerUsername() => $_has(3);
  @$pb.TagNumber(4)
  void clearOwnerUsername() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get name => $_getSZ(4);
  @$pb.TagNumber(5)
  set name($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasName() => $_has(4);
  @$pb.TagNumber(5)
  void clearName() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get description => $_getSZ(5);
  @$pb.TagNumber(6)
  set description($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDescription() => $_has(5);
  @$pb.TagNumber(6)
  void clearDescription() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get valueType => $_getSZ(6);
  @$pb.TagNumber(7)
  set valueType($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasValueType() => $_has(6);
  @$pb.TagNumber(7)
  void clearValueType() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get unit => $_getSZ(7);
  @$pb.TagNumber(8)
  set unit($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasUnit() => $_has(7);
  @$pb.TagNumber(8)
  void clearUnit() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get frequency => $_getSZ(8);
  @$pb.TagNumber(9)
  set frequency($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasFrequency() => $_has(8);
  @$pb.TagNumber(9)
  void clearFrequency() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get aggregation => $_getSZ(9);
  @$pb.TagNumber(10)
  set aggregation($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasAggregation() => $_has(9);
  @$pb.TagNumber(10)
  void clearAggregation() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.int get followerCount => $_getIZ(10);
  @$pb.TagNumber(11)
  set followerCount($core.int value) => $_setSignedInt32(10, value);
  @$pb.TagNumber(11)
  $core.bool hasFollowerCount() => $_has(10);
  @$pb.TagNumber(11)
  void clearFollowerCount() => $_clearField(11);

  @$pb.TagNumber(12)
  $0.Timestamp get lastEntryAt => $_getN(11);
  @$pb.TagNumber(12)
  set lastEntryAt($0.Timestamp value) => $_setField(12, value);
  @$pb.TagNumber(12)
  $core.bool hasLastEntryAt() => $_has(11);
  @$pb.TagNumber(12)
  void clearLastEntryAt() => $_clearField(12);
  @$pb.TagNumber(12)
  $0.Timestamp ensureLastEntryAt() => $_ensure(11);
}

/// One scope of a ranking. Figures are unset while too few people take part.
class RankingScope extends $pb.GeneratedMessage {
  factory RankingScope({
    $core.String? name,
    $core.int? participants,
    $core.double? myValue,
    $core.int? myRank,
    $core.double? topValue,
    $core.double? median,
    $core.double? belowShare,
  }) {
    final result = RankingScope._();
    if (name != null) result.name = name;
    if (participants != null) result.participants = participants;
    if (myValue != null) result.myValue = myValue;
    if (myRank != null) result.myRank = myRank;
    if (topValue != null) result.topValue = topValue;
    if (median != null) result.median = median;
    if (belowShare != null) result.belowShare = belowShare;
    return result;
  }

  RankingScope._();

  factory RankingScope.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RankingScope()..mergeFromBuffer(data, registry);
  factory RankingScope.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RankingScope()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RankingScope',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: RankingScope.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aI(2, _omitFieldNames ? '' : 'participants')
    ..aD(3, _omitFieldNames ? '' : 'myValue')
    ..aI(4, _omitFieldNames ? '' : 'myRank')
    ..aD(5, _omitFieldNames ? '' : 'topValue')
    ..aD(6, _omitFieldNames ? '' : 'median')
    ..aD(7, _omitFieldNames ? '' : 'belowShare')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RankingScope clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RankingScope copyWith(void Function(RankingScope) updates) =>
      super.copyWith((message) => updates(message as RankingScope))
          as RankingScope;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RankingScope() / RankingScope.new instead')
  static RankingScope create() => RankingScope._();
  static $pb.GeneratedMessage $_createMessage() => RankingScope._();
  @$core.override
  RankingScope createEmptyInstance() => RankingScope._();
  @$core.pragma('dart2js:noInline')
  static RankingScope getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RankingScope>(
          RankingScope.$_createMessage);
  static RankingScope? _defaultInstance;

  /// Country code or town; unset for the world.
  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get participants => $_getIZ(1);
  @$pb.TagNumber(2)
  set participants($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasParticipants() => $_has(1);
  @$pb.TagNumber(2)
  void clearParticipants() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.double get myValue => $_getN(2);
  @$pb.TagNumber(3)
  set myValue($core.double value) => $_setDouble(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMyValue() => $_has(2);
  @$pb.TagNumber(3)
  void clearMyValue() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get myRank => $_getIZ(3);
  @$pb.TagNumber(4)
  set myRank($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMyRank() => $_has(3);
  @$pb.TagNumber(4)
  void clearMyRank() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.double get topValue => $_getN(4);
  @$pb.TagNumber(5)
  set topValue($core.double value) => $_setDouble(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTopValue() => $_has(4);
  @$pb.TagNumber(5)
  void clearTopValue() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.double get median => $_getN(5);
  @$pb.TagNumber(6)
  set median($core.double value) => $_setDouble(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMedian() => $_has(5);
  @$pb.TagNumber(6)
  void clearMedian() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.double get belowShare => $_getN(6);
  @$pb.TagNumber(7)
  set belowShare($core.double value) => $_setDouble(6, value);
  @$pb.TagNumber(7)
  $core.bool hasBelowShare() => $_has(6);
  @$pb.TagNumber(7)
  void clearBelowShare() => $_clearField(7);
}

class UpsertProfileRequest extends $pb.GeneratedMessage {
  factory UpsertProfileRequest({
    Profile? profile,
  }) {
    final result = UpsertProfileRequest._();
    if (profile != null) result.profile = profile;
    return result;
  }

  UpsertProfileRequest._();

  factory UpsertProfileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertProfileRequest()..mergeFromBuffer(data, registry);
  factory UpsertProfileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertProfileRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpsertProfileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: UpsertProfileRequest.$_createMessage)
    ..aOM<Profile>(1, _omitFieldNames ? '' : 'profile',
        subBuilder: Profile.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertProfileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertProfileRequest copyWith(void Function(UpsertProfileRequest) updates) =>
      super.copyWith((message) => updates(message as UpsertProfileRequest))
          as UpsertProfileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpsertProfileRequest() / UpsertProfileRequest.new instead')
  static UpsertProfileRequest create() => UpsertProfileRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpsertProfileRequest._();
  @$core.override
  UpsertProfileRequest createEmptyInstance() => UpsertProfileRequest._();
  @$core.pragma('dart2js:noInline')
  static UpsertProfileRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpsertProfileRequest>(
          UpsertProfileRequest.$_createMessage);
  static UpsertProfileRequest? _defaultInstance;

  @$pb.TagNumber(1)
  Profile get profile => $_getN(0);
  @$pb.TagNumber(1)
  set profile(Profile value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasProfile() => $_has(0);
  @$pb.TagNumber(1)
  void clearProfile() => $_clearField(1);
  @$pb.TagNumber(1)
  Profile ensureProfile() => $_ensure(0);
}

class UpsertProfileResponse extends $pb.GeneratedMessage {
  factory UpsertProfileResponse() => UpsertProfileResponse._();

  UpsertProfileResponse._();

  factory UpsertProfileResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertProfileResponse()..mergeFromBuffer(data, registry);
  factory UpsertProfileResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpsertProfileResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpsertProfileResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: UpsertProfileResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertProfileResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpsertProfileResponse copyWith(
          void Function(UpsertProfileResponse) updates) =>
      super.copyWith((message) => updates(message as UpsertProfileResponse))
          as UpsertProfileResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpsertProfileResponse() / UpsertProfileResponse.new instead')
  static UpsertProfileResponse create() => UpsertProfileResponse._();
  static $pb.GeneratedMessage $_createMessage() => UpsertProfileResponse._();
  @$core.override
  UpsertProfileResponse createEmptyInstance() => UpsertProfileResponse._();
  @$core.pragma('dart2js:noInline')
  static UpsertProfileResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpsertProfileResponse>(
          UpsertProfileResponse.$_createMessage);
  static UpsertProfileResponse? _defaultInstance;
}

class PushTrackRequest extends $pb.GeneratedMessage {
  factory PushTrackRequest({
    Track? track,
  }) {
    final result = PushTrackRequest._();
    if (track != null) result.track = track;
    return result;
  }

  PushTrackRequest._();

  factory PushTrackRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTrackRequest()..mergeFromBuffer(data, registry);
  factory PushTrackRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTrackRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushTrackRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PushTrackRequest.$_createMessage)
    ..aOM<Track>(1, _omitFieldNames ? '' : 'track',
        subBuilder: Track.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTrackRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTrackRequest copyWith(void Function(PushTrackRequest) updates) =>
      super.copyWith((message) => updates(message as PushTrackRequest))
          as PushTrackRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushTrackRequest() / PushTrackRequest.new instead')
  static PushTrackRequest create() => PushTrackRequest._();
  static $pb.GeneratedMessage $_createMessage() => PushTrackRequest._();
  @$core.override
  PushTrackRequest createEmptyInstance() => PushTrackRequest._();
  @$core.pragma('dart2js:noInline')
  static PushTrackRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PushTrackRequest>(
          PushTrackRequest.$_createMessage);
  static PushTrackRequest? _defaultInstance;

  @$pb.TagNumber(1)
  Track get track => $_getN(0);
  @$pb.TagNumber(1)
  set track(Track value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTrack() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrack() => $_clearField(1);
  @$pb.TagNumber(1)
  Track ensureTrack() => $_ensure(0);
}

class PushTrackResponse extends $pb.GeneratedMessage {
  factory PushTrackResponse({
    Track? track,
  }) {
    final result = PushTrackResponse._();
    if (track != null) result.track = track;
    return result;
  }

  PushTrackResponse._();

  factory PushTrackResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTrackResponse()..mergeFromBuffer(data, registry);
  factory PushTrackResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushTrackResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushTrackResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PushTrackResponse.$_createMessage)
    ..aOM<Track>(1, _omitFieldNames ? '' : 'track',
        subBuilder: Track.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTrackResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushTrackResponse copyWith(void Function(PushTrackResponse) updates) =>
      super.copyWith((message) => updates(message as PushTrackResponse))
          as PushTrackResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushTrackResponse() / PushTrackResponse.new instead')
  static PushTrackResponse create() => PushTrackResponse._();
  static $pb.GeneratedMessage $_createMessage() => PushTrackResponse._();
  @$core.override
  PushTrackResponse createEmptyInstance() => PushTrackResponse._();
  @$core.pragma('dart2js:noInline')
  static PushTrackResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PushTrackResponse>(
          PushTrackResponse.$_createMessage);
  static PushTrackResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Track get track => $_getN(0);
  @$pb.TagNumber(1)
  set track(Track value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTrack() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrack() => $_clearField(1);
  @$pb.TagNumber(1)
  Track ensureTrack() => $_ensure(0);
}

class PushEntryRequest extends $pb.GeneratedMessage {
  factory PushEntryRequest({
    Entry? entry,
  }) {
    final result = PushEntryRequest._();
    if (entry != null) result.entry = entry;
    return result;
  }

  PushEntryRequest._();

  factory PushEntryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryRequest()..mergeFromBuffer(data, registry);
  factory PushEntryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushEntryRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PushEntryRequest.$_createMessage)
    ..aOM<Entry>(1, _omitFieldNames ? '' : 'entry',
        subBuilder: Entry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryRequest copyWith(void Function(PushEntryRequest) updates) =>
      super.copyWith((message) => updates(message as PushEntryRequest))
          as PushEntryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushEntryRequest() / PushEntryRequest.new instead')
  static PushEntryRequest create() => PushEntryRequest._();
  static $pb.GeneratedMessage $_createMessage() => PushEntryRequest._();
  @$core.override
  PushEntryRequest createEmptyInstance() => PushEntryRequest._();
  @$core.pragma('dart2js:noInline')
  static PushEntryRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PushEntryRequest>(
          PushEntryRequest.$_createMessage);
  static PushEntryRequest? _defaultInstance;

  @$pb.TagNumber(1)
  Entry get entry => $_getN(0);
  @$pb.TagNumber(1)
  set entry(Entry value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasEntry() => $_has(0);
  @$pb.TagNumber(1)
  void clearEntry() => $_clearField(1);
  @$pb.TagNumber(1)
  Entry ensureEntry() => $_ensure(0);
}

class PushEntryResponse extends $pb.GeneratedMessage {
  factory PushEntryResponse({
    Entry? entry,
  }) {
    final result = PushEntryResponse._();
    if (entry != null) result.entry = entry;
    return result;
  }

  PushEntryResponse._();

  factory PushEntryResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryResponse()..mergeFromBuffer(data, registry);
  factory PushEntryResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushEntryResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PushEntryResponse.$_createMessage)
    ..aOM<Entry>(1, _omitFieldNames ? '' : 'entry',
        subBuilder: Entry.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryResponse copyWith(void Function(PushEntryResponse) updates) =>
      super.copyWith((message) => updates(message as PushEntryResponse))
          as PushEntryResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PushEntryResponse() / PushEntryResponse.new instead')
  static PushEntryResponse create() => PushEntryResponse._();
  static $pb.GeneratedMessage $_createMessage() => PushEntryResponse._();
  @$core.override
  PushEntryResponse createEmptyInstance() => PushEntryResponse._();
  @$core.pragma('dart2js:noInline')
  static PushEntryResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PushEntryResponse>(
          PushEntryResponse.$_createMessage);
  static PushEntryResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Entry get entry => $_getN(0);
  @$pb.TagNumber(1)
  set entry(Entry value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasEntry() => $_has(0);
  @$pb.TagNumber(1)
  void clearEntry() => $_clearField(1);
  @$pb.TagNumber(1)
  Entry ensureEntry() => $_ensure(0);
}

class PushEntryPlaceRequest extends $pb.GeneratedMessage {
  factory PushEntryPlaceRequest({
    EntryPlace? place,
  }) {
    final result = PushEntryPlaceRequest._();
    if (place != null) result.place = place;
    return result;
  }

  PushEntryPlaceRequest._();

  factory PushEntryPlaceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryPlaceRequest()..mergeFromBuffer(data, registry);
  factory PushEntryPlaceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryPlaceRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushEntryPlaceRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PushEntryPlaceRequest.$_createMessage)
    ..aOM<EntryPlace>(1, _omitFieldNames ? '' : 'place',
        subBuilder: EntryPlace.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryPlaceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryPlaceRequest copyWith(
          void Function(PushEntryPlaceRequest) updates) =>
      super.copyWith((message) => updates(message as PushEntryPlaceRequest))
          as PushEntryPlaceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PushEntryPlaceRequest() / PushEntryPlaceRequest.new instead')
  static PushEntryPlaceRequest create() => PushEntryPlaceRequest._();
  static $pb.GeneratedMessage $_createMessage() => PushEntryPlaceRequest._();
  @$core.override
  PushEntryPlaceRequest createEmptyInstance() => PushEntryPlaceRequest._();
  @$core.pragma('dart2js:noInline')
  static PushEntryPlaceRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushEntryPlaceRequest>(
          PushEntryPlaceRequest.$_createMessage);
  static PushEntryPlaceRequest? _defaultInstance;

  @$pb.TagNumber(1)
  EntryPlace get place => $_getN(0);
  @$pb.TagNumber(1)
  set place(EntryPlace value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasPlace() => $_has(0);
  @$pb.TagNumber(1)
  void clearPlace() => $_clearField(1);
  @$pb.TagNumber(1)
  EntryPlace ensurePlace() => $_ensure(0);
}

class PushEntryPlaceResponse extends $pb.GeneratedMessage {
  factory PushEntryPlaceResponse() => PushEntryPlaceResponse._();

  PushEntryPlaceResponse._();

  factory PushEntryPlaceResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryPlaceResponse()..mergeFromBuffer(data, registry);
  factory PushEntryPlaceResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PushEntryPlaceResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PushEntryPlaceResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PushEntryPlaceResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryPlaceResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PushEntryPlaceResponse copyWith(
          void Function(PushEntryPlaceResponse) updates) =>
      super.copyWith((message) => updates(message as PushEntryPlaceResponse))
          as PushEntryPlaceResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PushEntryPlaceResponse() / PushEntryPlaceResponse.new instead')
  static PushEntryPlaceResponse create() => PushEntryPlaceResponse._();
  static $pb.GeneratedMessage $_createMessage() => PushEntryPlaceResponse._();
  @$core.override
  PushEntryPlaceResponse createEmptyInstance() => PushEntryPlaceResponse._();
  @$core.pragma('dart2js:noInline')
  static PushEntryPlaceResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PushEntryPlaceResponse>(
          PushEntryPlaceResponse.$_createMessage);
  static PushEntryPlaceResponse? _defaultInstance;
}

class FollowTrackRequest extends $pb.GeneratedMessage {
  factory FollowTrackRequest({
    $core.String? trackId,
  }) {
    final result = FollowTrackRequest._();
    if (trackId != null) result.trackId = trackId;
    return result;
  }

  FollowTrackRequest._();

  factory FollowTrackRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FollowTrackRequest()..mergeFromBuffer(data, registry);
  factory FollowTrackRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FollowTrackRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FollowTrackRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: FollowTrackRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FollowTrackRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FollowTrackRequest copyWith(void Function(FollowTrackRequest) updates) =>
      super.copyWith((message) => updates(message as FollowTrackRequest))
          as FollowTrackRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FollowTrackRequest() / FollowTrackRequest.new instead')
  static FollowTrackRequest create() => FollowTrackRequest._();
  static $pb.GeneratedMessage $_createMessage() => FollowTrackRequest._();
  @$core.override
  FollowTrackRequest createEmptyInstance() => FollowTrackRequest._();
  @$core.pragma('dart2js:noInline')
  static FollowTrackRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FollowTrackRequest>(
          FollowTrackRequest.$_createMessage);
  static FollowTrackRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);
}

class FollowTrackResponse extends $pb.GeneratedMessage {
  factory FollowTrackResponse() => FollowTrackResponse._();

  FollowTrackResponse._();

  factory FollowTrackResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FollowTrackResponse()..mergeFromBuffer(data, registry);
  factory FollowTrackResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FollowTrackResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FollowTrackResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: FollowTrackResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FollowTrackResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FollowTrackResponse copyWith(void Function(FollowTrackResponse) updates) =>
      super.copyWith((message) => updates(message as FollowTrackResponse))
          as FollowTrackResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use FollowTrackResponse() / FollowTrackResponse.new instead')
  static FollowTrackResponse create() => FollowTrackResponse._();
  static $pb.GeneratedMessage $_createMessage() => FollowTrackResponse._();
  @$core.override
  FollowTrackResponse createEmptyInstance() => FollowTrackResponse._();
  @$core.pragma('dart2js:noInline')
  static FollowTrackResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FollowTrackResponse>(
          FollowTrackResponse.$_createMessage);
  static FollowTrackResponse? _defaultInstance;
}

class LeaveTrackRequest extends $pb.GeneratedMessage {
  factory LeaveTrackRequest({
    $core.String? trackId,
  }) {
    final result = LeaveTrackRequest._();
    if (trackId != null) result.trackId = trackId;
    return result;
  }

  LeaveTrackRequest._();

  factory LeaveTrackRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeaveTrackRequest()..mergeFromBuffer(data, registry);
  factory LeaveTrackRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeaveTrackRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LeaveTrackRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: LeaveTrackRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeaveTrackRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeaveTrackRequest copyWith(void Function(LeaveTrackRequest) updates) =>
      super.copyWith((message) => updates(message as LeaveTrackRequest))
          as LeaveTrackRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LeaveTrackRequest() / LeaveTrackRequest.new instead')
  static LeaveTrackRequest create() => LeaveTrackRequest._();
  static $pb.GeneratedMessage $_createMessage() => LeaveTrackRequest._();
  @$core.override
  LeaveTrackRequest createEmptyInstance() => LeaveTrackRequest._();
  @$core.pragma('dart2js:noInline')
  static LeaveTrackRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LeaveTrackRequest>(
          LeaveTrackRequest.$_createMessage);
  static LeaveTrackRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);
}

class LeaveTrackResponse extends $pb.GeneratedMessage {
  factory LeaveTrackResponse() => LeaveTrackResponse._();

  LeaveTrackResponse._();

  factory LeaveTrackResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeaveTrackResponse()..mergeFromBuffer(data, registry);
  factory LeaveTrackResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LeaveTrackResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LeaveTrackResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: LeaveTrackResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeaveTrackResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LeaveTrackResponse copyWith(void Function(LeaveTrackResponse) updates) =>
      super.copyWith((message) => updates(message as LeaveTrackResponse))
          as LeaveTrackResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LeaveTrackResponse() / LeaveTrackResponse.new instead')
  static LeaveTrackResponse create() => LeaveTrackResponse._();
  static $pb.GeneratedMessage $_createMessage() => LeaveTrackResponse._();
  @$core.override
  LeaveTrackResponse createEmptyInstance() => LeaveTrackResponse._();
  @$core.pragma('dart2js:noInline')
  static LeaveTrackResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LeaveTrackResponse>(
          LeaveTrackResponse.$_createMessage);
  static LeaveTrackResponse? _defaultInstance;
}

class SetNotificationsRequest extends $pb.GeneratedMessage {
  factory SetNotificationsRequest({
    $core.String? trackId,
    $core.bool? enabled,
  }) {
    final result = SetNotificationsRequest._();
    if (trackId != null) result.trackId = trackId;
    if (enabled != null) result.enabled = enabled;
    return result;
  }

  SetNotificationsRequest._();

  factory SetNotificationsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetNotificationsRequest()..mergeFromBuffer(data, registry);
  factory SetNotificationsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetNotificationsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetNotificationsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: SetNotificationsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..aOB(2, _omitFieldNames ? '' : 'enabled')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetNotificationsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetNotificationsRequest copyWith(
          void Function(SetNotificationsRequest) updates) =>
      super.copyWith((message) => updates(message as SetNotificationsRequest))
          as SetNotificationsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetNotificationsRequest() / SetNotificationsRequest.new instead')
  static SetNotificationsRequest create() => SetNotificationsRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetNotificationsRequest._();
  @$core.override
  SetNotificationsRequest createEmptyInstance() => SetNotificationsRequest._();
  @$core.pragma('dart2js:noInline')
  static SetNotificationsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetNotificationsRequest>(
          SetNotificationsRequest.$_createMessage);
  static SetNotificationsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get enabled => $_getBF(1);
  @$pb.TagNumber(2)
  set enabled($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEnabled() => $_has(1);
  @$pb.TagNumber(2)
  void clearEnabled() => $_clearField(2);
}

class SetNotificationsResponse extends $pb.GeneratedMessage {
  factory SetNotificationsResponse() => SetNotificationsResponse._();

  SetNotificationsResponse._();

  factory SetNotificationsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetNotificationsResponse()..mergeFromBuffer(data, registry);
  factory SetNotificationsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetNotificationsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetNotificationsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: SetNotificationsResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetNotificationsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetNotificationsResponse copyWith(
          void Function(SetNotificationsResponse) updates) =>
      super.copyWith((message) => updates(message as SetNotificationsResponse))
          as SetNotificationsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetNotificationsResponse() / SetNotificationsResponse.new instead')
  static SetNotificationsResponse create() => SetNotificationsResponse._();
  static $pb.GeneratedMessage $_createMessage() => SetNotificationsResponse._();
  @$core.override
  SetNotificationsResponse createEmptyInstance() =>
      SetNotificationsResponse._();
  @$core.pragma('dart2js:noInline')
  static SetNotificationsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetNotificationsResponse>(
          SetNotificationsResponse.$_createMessage);
  static SetNotificationsResponse? _defaultInstance;
}

class AddMemberRequest extends $pb.GeneratedMessage {
  factory AddMemberRequest({
    $core.String? trackId,
    $core.String? userId,
    $core.String? role,
  }) {
    final result = AddMemberRequest._();
    if (trackId != null) result.trackId = trackId;
    if (userId != null) result.userId = userId;
    if (role != null) result.role = role;
    return result;
  }

  AddMemberRequest._();

  factory AddMemberRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMemberRequest()..mergeFromBuffer(data, registry);
  factory AddMemberRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMemberRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddMemberRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: AddMemberRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..aOS(2, _omitFieldNames ? '' : 'userId')
    ..aOS(3, _omitFieldNames ? '' : 'role')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMemberRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMemberRequest copyWith(void Function(AddMemberRequest) updates) =>
      super.copyWith((message) => updates(message as AddMemberRequest))
          as AddMemberRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddMemberRequest() / AddMemberRequest.new instead')
  static AddMemberRequest create() => AddMemberRequest._();
  static $pb.GeneratedMessage $_createMessage() => AddMemberRequest._();
  @$core.override
  AddMemberRequest createEmptyInstance() => AddMemberRequest._();
  @$core.pragma('dart2js:noInline')
  static AddMemberRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AddMemberRequest>(
          AddMemberRequest.$_createMessage);
  static AddMemberRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get userId => $_getSZ(1);
  @$pb.TagNumber(2)
  set userId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserId() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserId() => $_clearField(2);

  /// contributor or follower.
  @$pb.TagNumber(3)
  $core.String get role => $_getSZ(2);
  @$pb.TagNumber(3)
  set role($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRole() => $_has(2);
  @$pb.TagNumber(3)
  void clearRole() => $_clearField(3);
}

class AddMemberResponse extends $pb.GeneratedMessage {
  factory AddMemberResponse() => AddMemberResponse._();

  AddMemberResponse._();

  factory AddMemberResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMemberResponse()..mergeFromBuffer(data, registry);
  factory AddMemberResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AddMemberResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AddMemberResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: AddMemberResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMemberResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AddMemberResponse copyWith(void Function(AddMemberResponse) updates) =>
      super.copyWith((message) => updates(message as AddMemberResponse))
          as AddMemberResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AddMemberResponse() / AddMemberResponse.new instead')
  static AddMemberResponse create() => AddMemberResponse._();
  static $pb.GeneratedMessage $_createMessage() => AddMemberResponse._();
  @$core.override
  AddMemberResponse createEmptyInstance() => AddMemberResponse._();
  @$core.pragma('dart2js:noInline')
  static AddMemberResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AddMemberResponse>(
          AddMemberResponse.$_createMessage);
  static AddMemberResponse? _defaultInstance;
}

class CreateInvitationRequest extends $pb.GeneratedMessage {
  factory CreateInvitationRequest({
    $core.String? id,
    $core.String? trackId,
    $core.String? inviteCode,
    $core.String? role,
    $0.Timestamp? expiresAt,
  }) {
    final result = CreateInvitationRequest._();
    if (id != null) result.id = id;
    if (trackId != null) result.trackId = trackId;
    if (inviteCode != null) result.inviteCode = inviteCode;
    if (role != null) result.role = role;
    if (expiresAt != null) result.expiresAt = expiresAt;
    return result;
  }

  CreateInvitationRequest._();

  factory CreateInvitationRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateInvitationRequest()..mergeFromBuffer(data, registry);
  factory CreateInvitationRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateInvitationRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateInvitationRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: CreateInvitationRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'trackId')
    ..aOS(3, _omitFieldNames ? '' : 'inviteCode')
    ..aOS(4, _omitFieldNames ? '' : 'role')
    ..aOM<$0.Timestamp>(5, _omitFieldNames ? '' : 'expiresAt',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateInvitationRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateInvitationRequest copyWith(
          void Function(CreateInvitationRequest) updates) =>
      super.copyWith((message) => updates(message as CreateInvitationRequest))
          as CreateInvitationRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateInvitationRequest() / CreateInvitationRequest.new instead')
  static CreateInvitationRequest create() => CreateInvitationRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateInvitationRequest._();
  @$core.override
  CreateInvitationRequest createEmptyInstance() => CreateInvitationRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateInvitationRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateInvitationRequest>(
          CreateInvitationRequest.$_createMessage);
  static CreateInvitationRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get trackId => $_getSZ(1);
  @$pb.TagNumber(2)
  set trackId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTrackId() => $_has(1);
  @$pb.TagNumber(2)
  void clearTrackId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get inviteCode => $_getSZ(2);
  @$pb.TagNumber(3)
  set inviteCode($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInviteCode() => $_has(2);
  @$pb.TagNumber(3)
  void clearInviteCode() => $_clearField(3);

  /// contributor or follower.
  @$pb.TagNumber(4)
  $core.String get role => $_getSZ(3);
  @$pb.TagNumber(4)
  set role($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRole() => $_has(3);
  @$pb.TagNumber(4)
  void clearRole() => $_clearField(4);

  @$pb.TagNumber(5)
  $0.Timestamp get expiresAt => $_getN(4);
  @$pb.TagNumber(5)
  set expiresAt($0.Timestamp value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasExpiresAt() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpiresAt() => $_clearField(5);
  @$pb.TagNumber(5)
  $0.Timestamp ensureExpiresAt() => $_ensure(4);
}

class CreateInvitationResponse extends $pb.GeneratedMessage {
  factory CreateInvitationResponse() => CreateInvitationResponse._();

  CreateInvitationResponse._();

  factory CreateInvitationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateInvitationResponse()..mergeFromBuffer(data, registry);
  factory CreateInvitationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateInvitationResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateInvitationResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: CreateInvitationResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateInvitationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateInvitationResponse copyWith(
          void Function(CreateInvitationResponse) updates) =>
      super.copyWith((message) => updates(message as CreateInvitationResponse))
          as CreateInvitationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateInvitationResponse() / CreateInvitationResponse.new instead')
  static CreateInvitationResponse create() => CreateInvitationResponse._();
  static $pb.GeneratedMessage $_createMessage() => CreateInvitationResponse._();
  @$core.override
  CreateInvitationResponse createEmptyInstance() =>
      CreateInvitationResponse._();
  @$core.pragma('dart2js:noInline')
  static CreateInvitationResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateInvitationResponse>(
          CreateInvitationResponse.$_createMessage);
  static CreateInvitationResponse? _defaultInstance;
}

class PreviewInvitationRequest extends $pb.GeneratedMessage {
  factory PreviewInvitationRequest({
    $core.String? inviteCode,
  }) {
    final result = PreviewInvitationRequest._();
    if (inviteCode != null) result.inviteCode = inviteCode;
    return result;
  }

  PreviewInvitationRequest._();

  factory PreviewInvitationRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PreviewInvitationRequest()..mergeFromBuffer(data, registry);
  factory PreviewInvitationRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PreviewInvitationRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PreviewInvitationRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PreviewInvitationRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'inviteCode')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PreviewInvitationRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PreviewInvitationRequest copyWith(
          void Function(PreviewInvitationRequest) updates) =>
      super.copyWith((message) => updates(message as PreviewInvitationRequest))
          as PreviewInvitationRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PreviewInvitationRequest() / PreviewInvitationRequest.new instead')
  static PreviewInvitationRequest create() => PreviewInvitationRequest._();
  static $pb.GeneratedMessage $_createMessage() => PreviewInvitationRequest._();
  @$core.override
  PreviewInvitationRequest createEmptyInstance() =>
      PreviewInvitationRequest._();
  @$core.pragma('dart2js:noInline')
  static PreviewInvitationRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PreviewInvitationRequest>(
          PreviewInvitationRequest.$_createMessage);
  static PreviewInvitationRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get inviteCode => $_getSZ(0);
  @$pb.TagNumber(1)
  set inviteCode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInviteCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearInviteCode() => $_clearField(1);
}

class PreviewInvitationResponse extends $pb.GeneratedMessage {
  factory PreviewInvitationResponse({
    $core.String? trackId,
    $core.String? trackName,
    $core.String? ownerId,
    $core.String? ownerName,
    $core.String? ownerAvatarUrl,
    $core.String? role,
    $core.bool? joined,
  }) {
    final result = PreviewInvitationResponse._();
    if (trackId != null) result.trackId = trackId;
    if (trackName != null) result.trackName = trackName;
    if (ownerId != null) result.ownerId = ownerId;
    if (ownerName != null) result.ownerName = ownerName;
    if (ownerAvatarUrl != null) result.ownerAvatarUrl = ownerAvatarUrl;
    if (role != null) result.role = role;
    if (joined != null) result.joined = joined;
    return result;
  }

  PreviewInvitationResponse._();

  factory PreviewInvitationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PreviewInvitationResponse()..mergeFromBuffer(data, registry);
  factory PreviewInvitationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PreviewInvitationResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PreviewInvitationResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PreviewInvitationResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..aOS(2, _omitFieldNames ? '' : 'trackName')
    ..aOS(3, _omitFieldNames ? '' : 'ownerId')
    ..aOS(4, _omitFieldNames ? '' : 'ownerName')
    ..aOS(5, _omitFieldNames ? '' : 'ownerAvatarUrl')
    ..aOS(6, _omitFieldNames ? '' : 'role')
    ..aOB(7, _omitFieldNames ? '' : 'joined')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PreviewInvitationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PreviewInvitationResponse copyWith(
          void Function(PreviewInvitationResponse) updates) =>
      super.copyWith((message) => updates(message as PreviewInvitationResponse))
          as PreviewInvitationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PreviewInvitationResponse() / PreviewInvitationResponse.new instead')
  static PreviewInvitationResponse create() => PreviewInvitationResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      PreviewInvitationResponse._();
  @$core.override
  PreviewInvitationResponse createEmptyInstance() =>
      PreviewInvitationResponse._();
  @$core.pragma('dart2js:noInline')
  static PreviewInvitationResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PreviewInvitationResponse>(
          PreviewInvitationResponse.$_createMessage);
  static PreviewInvitationResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get trackName => $_getSZ(1);
  @$pb.TagNumber(2)
  set trackName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTrackName() => $_has(1);
  @$pb.TagNumber(2)
  void clearTrackName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get ownerId => $_getSZ(2);
  @$pb.TagNumber(3)
  set ownerId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOwnerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearOwnerId() => $_clearField(3);

  /// Empty when the owner has no name.
  @$pb.TagNumber(4)
  $core.String get ownerName => $_getSZ(3);
  @$pb.TagNumber(4)
  set ownerName($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOwnerName() => $_has(3);
  @$pb.TagNumber(4)
  void clearOwnerName() => $_clearField(4);

  /// Empty when the owner has no photo.
  @$pb.TagNumber(5)
  $core.String get ownerAvatarUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set ownerAvatarUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOwnerAvatarUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearOwnerAvatarUrl() => $_clearField(5);

  /// contributor or follower.
  @$pb.TagNumber(6)
  $core.String get role => $_getSZ(5);
  @$pb.TagNumber(6)
  set role($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRole() => $_has(5);
  @$pb.TagNumber(6)
  void clearRole() => $_clearField(6);

  /// The caller already has everything the link offers.
  @$pb.TagNumber(7)
  $core.bool get joined => $_getBF(6);
  @$pb.TagNumber(7)
  set joined($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasJoined() => $_has(6);
  @$pb.TagNumber(7)
  void clearJoined() => $_clearField(7);
}

class RedeemInvitationRequest extends $pb.GeneratedMessage {
  factory RedeemInvitationRequest({
    $core.String? inviteCode,
  }) {
    final result = RedeemInvitationRequest._();
    if (inviteCode != null) result.inviteCode = inviteCode;
    return result;
  }

  RedeemInvitationRequest._();

  factory RedeemInvitationRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RedeemInvitationRequest()..mergeFromBuffer(data, registry);
  factory RedeemInvitationRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RedeemInvitationRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RedeemInvitationRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: RedeemInvitationRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'inviteCode')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RedeemInvitationRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RedeemInvitationRequest copyWith(
          void Function(RedeemInvitationRequest) updates) =>
      super.copyWith((message) => updates(message as RedeemInvitationRequest))
          as RedeemInvitationRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RedeemInvitationRequest() / RedeemInvitationRequest.new instead')
  static RedeemInvitationRequest create() => RedeemInvitationRequest._();
  static $pb.GeneratedMessage $_createMessage() => RedeemInvitationRequest._();
  @$core.override
  RedeemInvitationRequest createEmptyInstance() => RedeemInvitationRequest._();
  @$core.pragma('dart2js:noInline')
  static RedeemInvitationRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RedeemInvitationRequest>(
          RedeemInvitationRequest.$_createMessage);
  static RedeemInvitationRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get inviteCode => $_getSZ(0);
  @$pb.TagNumber(1)
  set inviteCode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInviteCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearInviteCode() => $_clearField(1);
}

class RedeemInvitationResponse extends $pb.GeneratedMessage {
  factory RedeemInvitationResponse({
    $core.String? trackId,
  }) {
    final result = RedeemInvitationResponse._();
    if (trackId != null) result.trackId = trackId;
    return result;
  }

  RedeemInvitationResponse._();

  factory RedeemInvitationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RedeemInvitationResponse()..mergeFromBuffer(data, registry);
  factory RedeemInvitationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RedeemInvitationResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RedeemInvitationResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: RedeemInvitationResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'trackId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RedeemInvitationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RedeemInvitationResponse copyWith(
          void Function(RedeemInvitationResponse) updates) =>
      super.copyWith((message) => updates(message as RedeemInvitationResponse))
          as RedeemInvitationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RedeemInvitationResponse() / RedeemInvitationResponse.new instead')
  static RedeemInvitationResponse create() => RedeemInvitationResponse._();
  static $pb.GeneratedMessage $_createMessage() => RedeemInvitationResponse._();
  @$core.override
  RedeemInvitationResponse createEmptyInstance() =>
      RedeemInvitationResponse._();
  @$core.pragma('dart2js:noInline')
  static RedeemInvitationResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RedeemInvitationResponse>(
          RedeemInvitationResponse.$_createMessage);
  static RedeemInvitationResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get trackId => $_getSZ(0);
  @$pb.TagNumber(1)
  set trackId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTrackId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTrackId() => $_clearField(1);
}

class PullChangesRequest extends $pb.GeneratedMessage {
  factory PullChangesRequest({
    $0.Timestamp? since,
  }) {
    final result = PullChangesRequest._();
    if (since != null) result.since = since;
    return result;
  }

  PullChangesRequest._();

  factory PullChangesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PullChangesRequest()..mergeFromBuffer(data, registry);
  factory PullChangesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PullChangesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PullChangesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PullChangesRequest.$_createMessage)
    ..aOM<$0.Timestamp>(1, _omitFieldNames ? '' : 'since',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PullChangesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PullChangesRequest copyWith(void Function(PullChangesRequest) updates) =>
      super.copyWith((message) => updates(message as PullChangesRequest))
          as PullChangesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PullChangesRequest() / PullChangesRequest.new instead')
  static PullChangesRequest create() => PullChangesRequest._();
  static $pb.GeneratedMessage $_createMessage() => PullChangesRequest._();
  @$core.override
  PullChangesRequest createEmptyInstance() => PullChangesRequest._();
  @$core.pragma('dart2js:noInline')
  static PullChangesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PullChangesRequest>(
          PullChangesRequest.$_createMessage);
  static PullChangesRequest? _defaultInstance;

  /// Unset returns everything.
  @$pb.TagNumber(1)
  $0.Timestamp get since => $_getN(0);
  @$pb.TagNumber(1)
  set since($0.Timestamp value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSince() => $_has(0);
  @$pb.TagNumber(1)
  void clearSince() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Timestamp ensureSince() => $_ensure(0);
}

class PullChangesResponse extends $pb.GeneratedMessage {
  factory PullChangesResponse({
    $0.Timestamp? serverTime,
    $core.Iterable<Track>? tracks,
    $core.Iterable<Member>? members,
    $core.Iterable<Entry>? entries,
    $core.Iterable<Profile>? profiles,
    $core.Iterable<$core.String>? revoked,
    $core.Iterable<Activity>? activities,
    $core.Iterable<EntryPlace>? entryPlaces,
    $core.Iterable<Profile>? blocked,
  }) {
    final result = PullChangesResponse._();
    if (serverTime != null) result.serverTime = serverTime;
    if (tracks != null) result.tracks.addAll(tracks);
    if (members != null) result.members.addAll(members);
    if (entries != null) result.entries.addAll(entries);
    if (profiles != null) result.profiles.addAll(profiles);
    if (revoked != null) result.revoked.addAll(revoked);
    if (activities != null) result.activities.addAll(activities);
    if (entryPlaces != null) result.entryPlaces.addAll(entryPlaces);
    if (blocked != null) result.blocked.addAll(blocked);
    return result;
  }

  PullChangesResponse._();

  factory PullChangesResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PullChangesResponse()..mergeFromBuffer(data, registry);
  factory PullChangesResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PullChangesResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PullChangesResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: PullChangesResponse.$_createMessage)
    ..aOM<$0.Timestamp>(1, _omitFieldNames ? '' : 'serverTime',
        subBuilder: $0.Timestamp.$_createMessage)
    ..pPM<Track>(2, _omitFieldNames ? '' : 'tracks',
        subBuilder: Track.$_createMessage)
    ..pPM<Member>(3, _omitFieldNames ? '' : 'members',
        subBuilder: Member.$_createMessage)
    ..pPM<Entry>(4, _omitFieldNames ? '' : 'entries',
        subBuilder: Entry.$_createMessage)
    ..pPM<Profile>(5, _omitFieldNames ? '' : 'profiles',
        subBuilder: Profile.$_createMessage)
    ..pPS(6, _omitFieldNames ? '' : 'revoked')
    ..pPM<Activity>(7, _omitFieldNames ? '' : 'activities',
        subBuilder: Activity.$_createMessage)
    ..pPM<EntryPlace>(8, _omitFieldNames ? '' : 'entryPlaces',
        subBuilder: EntryPlace.$_createMessage)
    ..pPM<Profile>(9, _omitFieldNames ? '' : 'blocked',
        subBuilder: Profile.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PullChangesResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PullChangesResponse copyWith(void Function(PullChangesResponse) updates) =>
      super.copyWith((message) => updates(message as PullChangesResponse))
          as PullChangesResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use PullChangesResponse() / PullChangesResponse.new instead')
  static PullChangesResponse create() => PullChangesResponse._();
  static $pb.GeneratedMessage $_createMessage() => PullChangesResponse._();
  @$core.override
  PullChangesResponse createEmptyInstance() => PullChangesResponse._();
  @$core.pragma('dart2js:noInline')
  static PullChangesResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PullChangesResponse>(
          PullChangesResponse.$_createMessage);
  static PullChangesResponse? _defaultInstance;

  /// Pass back as since, minus an overlap, on the next pull.
  @$pb.TagNumber(1)
  $0.Timestamp get serverTime => $_getN(0);
  @$pb.TagNumber(1)
  set serverTime($0.Timestamp value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasServerTime() => $_has(0);
  @$pb.TagNumber(1)
  void clearServerTime() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Timestamp ensureServerTime() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Track> get tracks => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<Member> get members => $_getList(2);

  @$pb.TagNumber(4)
  $pb.PbList<Entry> get entries => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbList<Profile> get profiles => $_getList(4);

  /// Ids of tracks the caller can no longer see.
  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get revoked => $_getList(5);

  @$pb.TagNumber(7)
  $pb.PbList<Activity> get activities => $_getList(6);

  /// The caller's own places only.
  @$pb.TagNumber(8)
  $pb.PbList<EntryPlace> get entryPlaces => $_getList(7);

  /// Everyone the caller has blocked, whatever since is.
  @$pb.TagNumber(9)
  $pb.PbList<Profile> get blocked => $_getList(8);
}

class SetBlockedRequest extends $pb.GeneratedMessage {
  factory SetBlockedRequest({
    $core.String? userId,
    $core.bool? blocked,
  }) {
    final result = SetBlockedRequest._();
    if (userId != null) result.userId = userId;
    if (blocked != null) result.blocked = blocked;
    return result;
  }

  SetBlockedRequest._();

  factory SetBlockedRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetBlockedRequest()..mergeFromBuffer(data, registry);
  factory SetBlockedRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetBlockedRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetBlockedRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: SetBlockedRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'userId')
    ..aOB(2, _omitFieldNames ? '' : 'blocked')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetBlockedRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetBlockedRequest copyWith(void Function(SetBlockedRequest) updates) =>
      super.copyWith((message) => updates(message as SetBlockedRequest))
          as SetBlockedRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetBlockedRequest() / SetBlockedRequest.new instead')
  static SetBlockedRequest create() => SetBlockedRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetBlockedRequest._();
  @$core.override
  SetBlockedRequest createEmptyInstance() => SetBlockedRequest._();
  @$core.pragma('dart2js:noInline')
  static SetBlockedRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetBlockedRequest>(
          SetBlockedRequest.$_createMessage);
  static SetBlockedRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get userId => $_getSZ(0);
  @$pb.TagNumber(1)
  set userId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserId() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get blocked => $_getBF(1);
  @$pb.TagNumber(2)
  set blocked($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBlocked() => $_has(1);
  @$pb.TagNumber(2)
  void clearBlocked() => $_clearField(2);
}

class SetBlockedResponse extends $pb.GeneratedMessage {
  factory SetBlockedResponse() => SetBlockedResponse._();

  SetBlockedResponse._();

  factory SetBlockedResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetBlockedResponse()..mergeFromBuffer(data, registry);
  factory SetBlockedResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetBlockedResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetBlockedResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: SetBlockedResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetBlockedResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetBlockedResponse copyWith(void Function(SetBlockedResponse) updates) =>
      super.copyWith((message) => updates(message as SetBlockedResponse))
          as SetBlockedResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SetBlockedResponse() / SetBlockedResponse.new instead')
  static SetBlockedResponse create() => SetBlockedResponse._();
  static $pb.GeneratedMessage $_createMessage() => SetBlockedResponse._();
  @$core.override
  SetBlockedResponse createEmptyInstance() => SetBlockedResponse._();
  @$core.pragma('dart2js:noInline')
  static SetBlockedResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetBlockedResponse>(
          SetBlockedResponse.$_createMessage);
  static SetBlockedResponse? _defaultInstance;
}

class ReportRequest extends $pb.GeneratedMessage {
  factory ReportRequest({
    $core.String? id,
    $core.String? trackId,
    $core.String? entryId,
    $core.String? userId,
    $core.String? reason,
    $core.String? details,
  }) {
    final result = ReportRequest._();
    if (id != null) result.id = id;
    if (trackId != null) result.trackId = trackId;
    if (entryId != null) result.entryId = entryId;
    if (userId != null) result.userId = userId;
    if (reason != null) result.reason = reason;
    if (details != null) result.details = details;
    return result;
  }

  ReportRequest._();

  factory ReportRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportRequest()..mergeFromBuffer(data, registry);
  factory ReportRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: ReportRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'trackId')
    ..aOS(3, _omitFieldNames ? '' : 'entryId')
    ..aOS(4, _omitFieldNames ? '' : 'userId')
    ..aOS(5, _omitFieldNames ? '' : 'reason')
    ..aOS(6, _omitFieldNames ? '' : 'details')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportRequest copyWith(void Function(ReportRequest) updates) =>
      super.copyWith((message) => updates(message as ReportRequest))
          as ReportRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportRequest() / ReportRequest.new instead')
  static ReportRequest create() => ReportRequest._();
  static $pb.GeneratedMessage $_createMessage() => ReportRequest._();
  @$core.override
  ReportRequest createEmptyInstance() => ReportRequest._();
  @$core.pragma('dart2js:noInline')
  static ReportRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportRequest>(
          ReportRequest.$_createMessage);
  static ReportRequest? _defaultInstance;

  /// Generated on the device; a repeated id is ignored.
  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  /// Exactly one of these three.
  @$pb.TagNumber(2)
  $core.String get trackId => $_getSZ(1);
  @$pb.TagNumber(2)
  set trackId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTrackId() => $_has(1);
  @$pb.TagNumber(2)
  void clearTrackId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get entryId => $_getSZ(2);
  @$pb.TagNumber(3)
  set entryId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEntryId() => $_has(2);
  @$pb.TagNumber(3)
  void clearEntryId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get userId => $_getSZ(3);
  @$pb.TagNumber(4)
  set userId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUserId() => $_has(3);
  @$pb.TagNumber(4)
  void clearUserId() => $_clearField(4);

  /// spam, harassment, hate, sexual, violence, self_harm, child_safety,
  /// privacy or other.
  @$pb.TagNumber(5)
  $core.String get reason => $_getSZ(4);
  @$pb.TagNumber(5)
  set reason($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasReason() => $_has(4);
  @$pb.TagNumber(5)
  void clearReason() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get details => $_getSZ(5);
  @$pb.TagNumber(6)
  set details($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDetails() => $_has(5);
  @$pb.TagNumber(6)
  void clearDetails() => $_clearField(6);
}

class ReportResponse extends $pb.GeneratedMessage {
  factory ReportResponse() => ReportResponse._();

  ReportResponse._();

  factory ReportResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportResponse()..mergeFromBuffer(data, registry);
  factory ReportResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ReportResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ReportResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: ReportResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ReportResponse copyWith(void Function(ReportResponse) updates) =>
      super.copyWith((message) => updates(message as ReportResponse))
          as ReportResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ReportResponse() / ReportResponse.new instead')
  static ReportResponse create() => ReportResponse._();
  static $pb.GeneratedMessage $_createMessage() => ReportResponse._();
  @$core.override
  ReportResponse createEmptyInstance() => ReportResponse._();
  @$core.pragma('dart2js:noInline')
  static ReportResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ReportResponse>(
          ReportResponse.$_createMessage);
  static ReportResponse? _defaultInstance;
}

class DeleteDataRequest extends $pb.GeneratedMessage {
  factory DeleteDataRequest({
    $core.String? what,
    $core.String? trackId,
    $0.Timestamp? recordedFrom,
    $0.Timestamp? recordedTo,
  }) {
    final result = DeleteDataRequest._();
    if (what != null) result.what = what;
    if (trackId != null) result.trackId = trackId;
    if (recordedFrom != null) result.recordedFrom = recordedFrom;
    if (recordedTo != null) result.recordedTo = recordedTo;
    return result;
  }

  DeleteDataRequest._();

  factory DeleteDataRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDataRequest()..mergeFromBuffer(data, registry);
  factory DeleteDataRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDataRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteDataRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DeleteDataRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'what')
    ..aOS(2, _omitFieldNames ? '' : 'trackId')
    ..aOM<$0.Timestamp>(3, _omitFieldNames ? '' : 'recordedFrom',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(4, _omitFieldNames ? '' : 'recordedTo',
        subBuilder: $0.Timestamp.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDataRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDataRequest copyWith(void Function(DeleteDataRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteDataRequest))
          as DeleteDataRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeleteDataRequest() / DeleteDataRequest.new instead')
  static DeleteDataRequest create() => DeleteDataRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteDataRequest._();
  @$core.override
  DeleteDataRequest createEmptyInstance() => DeleteDataRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteDataRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeleteDataRequest>(
          DeleteDataRequest.$_createMessage);
  static DeleteDataRequest? _defaultInstance;

  /// entries, or places to keep the entries and erase where they were recorded.
  @$pb.TagNumber(1)
  $core.String get what => $_getSZ(0);
  @$pb.TagNumber(1)
  set what($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasWhat() => $_has(0);
  @$pb.TagNumber(1)
  void clearWhat() => $_clearField(1);

  /// Only the caller's entries in this track.
  @$pb.TagNumber(2)
  $core.String get trackId => $_getSZ(1);
  @$pb.TagNumber(2)
  set trackId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTrackId() => $_has(1);
  @$pb.TagNumber(2)
  void clearTrackId() => $_clearField(2);

  /// Only entries recorded in this period; the end is not included.
  @$pb.TagNumber(3)
  $0.Timestamp get recordedFrom => $_getN(2);
  @$pb.TagNumber(3)
  set recordedFrom($0.Timestamp value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasRecordedFrom() => $_has(2);
  @$pb.TagNumber(3)
  void clearRecordedFrom() => $_clearField(3);
  @$pb.TagNumber(3)
  $0.Timestamp ensureRecordedFrom() => $_ensure(2);

  @$pb.TagNumber(4)
  $0.Timestamp get recordedTo => $_getN(3);
  @$pb.TagNumber(4)
  set recordedTo($0.Timestamp value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasRecordedTo() => $_has(3);
  @$pb.TagNumber(4)
  void clearRecordedTo() => $_clearField(4);
  @$pb.TagNumber(4)
  $0.Timestamp ensureRecordedTo() => $_ensure(3);
}

class DeleteDataResponse extends $pb.GeneratedMessage {
  factory DeleteDataResponse({
    $core.int? entries,
  }) {
    final result = DeleteDataResponse._();
    if (entries != null) result.entries = entries;
    return result;
  }

  DeleteDataResponse._();

  factory DeleteDataResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDataResponse()..mergeFromBuffer(data, registry);
  factory DeleteDataResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteDataResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteDataResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DeleteDataResponse.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'entries')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDataResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteDataResponse copyWith(void Function(DeleteDataResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteDataResponse))
          as DeleteDataResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeleteDataResponse() / DeleteDataResponse.new instead')
  static DeleteDataResponse create() => DeleteDataResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteDataResponse._();
  @$core.override
  DeleteDataResponse createEmptyInstance() => DeleteDataResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteDataResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteDataResponse>(
          DeleteDataResponse.$_createMessage);
  static DeleteDataResponse? _defaultInstance;

  /// How many entries it changed.
  @$pb.TagNumber(1)
  $core.int get entries => $_getIZ(0);
  @$pb.TagNumber(1)
  set entries($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasEntries() => $_has(0);
  @$pb.TagNumber(1)
  void clearEntries() => $_clearField(1);
}

class DeleteAccountRequest extends $pb.GeneratedMessage {
  factory DeleteAccountRequest() => DeleteAccountRequest._();

  DeleteAccountRequest._();

  factory DeleteAccountRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAccountRequest()..mergeFromBuffer(data, registry);
  factory DeleteAccountRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAccountRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteAccountRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DeleteAccountRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAccountRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAccountRequest copyWith(void Function(DeleteAccountRequest) updates) =>
      super.copyWith((message) => updates(message as DeleteAccountRequest))
          as DeleteAccountRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteAccountRequest() / DeleteAccountRequest.new instead')
  static DeleteAccountRequest create() => DeleteAccountRequest._();
  static $pb.GeneratedMessage $_createMessage() => DeleteAccountRequest._();
  @$core.override
  DeleteAccountRequest createEmptyInstance() => DeleteAccountRequest._();
  @$core.pragma('dart2js:noInline')
  static DeleteAccountRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteAccountRequest>(
          DeleteAccountRequest.$_createMessage);
  static DeleteAccountRequest? _defaultInstance;
}

class DeleteAccountResponse extends $pb.GeneratedMessage {
  factory DeleteAccountResponse() => DeleteAccountResponse._();

  DeleteAccountResponse._();

  factory DeleteAccountResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAccountResponse()..mergeFromBuffer(data, registry);
  factory DeleteAccountResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeleteAccountResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeleteAccountResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DeleteAccountResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAccountResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeleteAccountResponse copyWith(
          void Function(DeleteAccountResponse) updates) =>
      super.copyWith((message) => updates(message as DeleteAccountResponse))
          as DeleteAccountResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DeleteAccountResponse() / DeleteAccountResponse.new instead')
  static DeleteAccountResponse create() => DeleteAccountResponse._();
  static $pb.GeneratedMessage $_createMessage() => DeleteAccountResponse._();
  @$core.override
  DeleteAccountResponse createEmptyInstance() => DeleteAccountResponse._();
  @$core.pragma('dart2js:noInline')
  static DeleteAccountResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeleteAccountResponse>(
          DeleteAccountResponse.$_createMessage);
  static DeleteAccountResponse? _defaultInstance;
}

class DiscoverTracksRequest extends $pb.GeneratedMessage {
  factory DiscoverTracksRequest({
    $core.String? query,
    $core.int? limit,
  }) {
    final result = DiscoverTracksRequest._();
    if (query != null) result.query = query;
    if (limit != null) result.limit = limit;
    return result;
  }

  DiscoverTracksRequest._();

  factory DiscoverTracksRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DiscoverTracksRequest()..mergeFromBuffer(data, registry);
  factory DiscoverTracksRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DiscoverTracksRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DiscoverTracksRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DiscoverTracksRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'query')
    ..aI(2, _omitFieldNames ? '' : 'limit')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DiscoverTracksRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DiscoverTracksRequest copyWith(
          void Function(DiscoverTracksRequest) updates) =>
      super.copyWith((message) => updates(message as DiscoverTracksRequest))
          as DiscoverTracksRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DiscoverTracksRequest() / DiscoverTracksRequest.new instead')
  static DiscoverTracksRequest create() => DiscoverTracksRequest._();
  static $pb.GeneratedMessage $_createMessage() => DiscoverTracksRequest._();
  @$core.override
  DiscoverTracksRequest createEmptyInstance() => DiscoverTracksRequest._();
  @$core.pragma('dart2js:noInline')
  static DiscoverTracksRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DiscoverTracksRequest>(
          DiscoverTracksRequest.$_createMessage);
  static DiscoverTracksRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get query => $_getSZ(0);
  @$pb.TagNumber(1)
  set query($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasQuery() => $_has(0);
  @$pb.TagNumber(1)
  void clearQuery() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get limit => $_getIZ(1);
  @$pb.TagNumber(2)
  set limit($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);
}

class DiscoverTracksResponse extends $pb.GeneratedMessage {
  factory DiscoverTracksResponse({
    $core.Iterable<DiscoveredTrack>? tracks,
  }) {
    final result = DiscoverTracksResponse._();
    if (tracks != null) result.tracks.addAll(tracks);
    return result;
  }

  DiscoverTracksResponse._();

  factory DiscoverTracksResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DiscoverTracksResponse()..mergeFromBuffer(data, registry);
  factory DiscoverTracksResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DiscoverTracksResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DiscoverTracksResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: DiscoverTracksResponse.$_createMessage)
    ..pPM<DiscoveredTrack>(1, _omitFieldNames ? '' : 'tracks',
        subBuilder: DiscoveredTrack.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DiscoverTracksResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DiscoverTracksResponse copyWith(
          void Function(DiscoverTracksResponse) updates) =>
      super.copyWith((message) => updates(message as DiscoverTracksResponse))
          as DiscoverTracksResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DiscoverTracksResponse() / DiscoverTracksResponse.new instead')
  static DiscoverTracksResponse create() => DiscoverTracksResponse._();
  static $pb.GeneratedMessage $_createMessage() => DiscoverTracksResponse._();
  @$core.override
  DiscoverTracksResponse createEmptyInstance() => DiscoverTracksResponse._();
  @$core.pragma('dart2js:noInline')
  static DiscoverTracksResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DiscoverTracksResponse>(
          DiscoverTracksResponse.$_createMessage);
  static DiscoverTracksResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<DiscoveredTrack> get tracks => $_getList(0);
}

class SearchPeopleRequest extends $pb.GeneratedMessage {
  factory SearchPeopleRequest({
    $core.String? query,
  }) {
    final result = SearchPeopleRequest._();
    if (query != null) result.query = query;
    return result;
  }

  SearchPeopleRequest._();

  factory SearchPeopleRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchPeopleRequest()..mergeFromBuffer(data, registry);
  factory SearchPeopleRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchPeopleRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchPeopleRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: SearchPeopleRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'query')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchPeopleRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchPeopleRequest copyWith(void Function(SearchPeopleRequest) updates) =>
      super.copyWith((message) => updates(message as SearchPeopleRequest))
          as SearchPeopleRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use SearchPeopleRequest() / SearchPeopleRequest.new instead')
  static SearchPeopleRequest create() => SearchPeopleRequest._();
  static $pb.GeneratedMessage $_createMessage() => SearchPeopleRequest._();
  @$core.override
  SearchPeopleRequest createEmptyInstance() => SearchPeopleRequest._();
  @$core.pragma('dart2js:noInline')
  static SearchPeopleRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchPeopleRequest>(
          SearchPeopleRequest.$_createMessage);
  static SearchPeopleRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get query => $_getSZ(0);
  @$pb.TagNumber(1)
  set query($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasQuery() => $_has(0);
  @$pb.TagNumber(1)
  void clearQuery() => $_clearField(1);
}

class SearchPeopleResponse extends $pb.GeneratedMessage {
  factory SearchPeopleResponse({
    $core.Iterable<Profile>? people,
  }) {
    final result = SearchPeopleResponse._();
    if (people != null) result.people.addAll(people);
    return result;
  }

  SearchPeopleResponse._();

  factory SearchPeopleResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchPeopleResponse()..mergeFromBuffer(data, registry);
  factory SearchPeopleResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SearchPeopleResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SearchPeopleResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: SearchPeopleResponse.$_createMessage)
    ..pPM<Profile>(1, _omitFieldNames ? '' : 'people',
        subBuilder: Profile.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchPeopleResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SearchPeopleResponse copyWith(void Function(SearchPeopleResponse) updates) =>
      super.copyWith((message) => updates(message as SearchPeopleResponse))
          as SearchPeopleResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SearchPeopleResponse() / SearchPeopleResponse.new instead')
  static SearchPeopleResponse create() => SearchPeopleResponse._();
  static $pb.GeneratedMessage $_createMessage() => SearchPeopleResponse._();
  @$core.override
  SearchPeopleResponse createEmptyInstance() => SearchPeopleResponse._();
  @$core.pragma('dart2js:noInline')
  static SearchPeopleResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SearchPeopleResponse>(
          SearchPeopleResponse.$_createMessage);
  static SearchPeopleResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Profile> get people => $_getList(0);
}

class CreateActivityRequest extends $pb.GeneratedMessage {
  factory CreateActivityRequest({
    $core.String? name,
    $core.String? valueType,
    $core.String? unit,
    $core.Iterable<$core.String>? aggregations,
    $core.String? better,
  }) {
    final result = CreateActivityRequest._();
    if (name != null) result.name = name;
    if (valueType != null) result.valueType = valueType;
    if (unit != null) result.unit = unit;
    if (aggregations != null) result.aggregations.addAll(aggregations);
    if (better != null) result.better = better;
    return result;
  }

  CreateActivityRequest._();

  factory CreateActivityRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateActivityRequest()..mergeFromBuffer(data, registry);
  factory CreateActivityRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateActivityRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateActivityRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: CreateActivityRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'valueType')
    ..aOS(3, _omitFieldNames ? '' : 'unit')
    ..pPS(4, _omitFieldNames ? '' : 'aggregations')
    ..aOS(5, _omitFieldNames ? '' : 'better')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateActivityRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateActivityRequest copyWith(
          void Function(CreateActivityRequest) updates) =>
      super.copyWith((message) => updates(message as CreateActivityRequest))
          as CreateActivityRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateActivityRequest() / CreateActivityRequest.new instead')
  static CreateActivityRequest create() => CreateActivityRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateActivityRequest._();
  @$core.override
  CreateActivityRequest createEmptyInstance() => CreateActivityRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateActivityRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateActivityRequest>(
          CreateActivityRequest.$_createMessage);
  static CreateActivityRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get valueType => $_getSZ(1);
  @$pb.TagNumber(2)
  set valueType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasValueType() => $_has(1);
  @$pb.TagNumber(2)
  void clearValueType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get unit => $_getSZ(2);
  @$pb.TagNumber(3)
  set unit($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUnit() => $_has(2);
  @$pb.TagNumber(3)
  void clearUnit() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get aggregations => $_getList(3);

  @$pb.TagNumber(5)
  $core.String get better => $_getSZ(4);
  @$pb.TagNumber(5)
  set better($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBetter() => $_has(4);
  @$pb.TagNumber(5)
  void clearBetter() => $_clearField(5);
}

class CreateActivityResponse extends $pb.GeneratedMessage {
  factory CreateActivityResponse({
    Activity? activity,
  }) {
    final result = CreateActivityResponse._();
    if (activity != null) result.activity = activity;
    return result;
  }

  CreateActivityResponse._();

  factory CreateActivityResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateActivityResponse()..mergeFromBuffer(data, registry);
  factory CreateActivityResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateActivityResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateActivityResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: CreateActivityResponse.$_createMessage)
    ..aOM<Activity>(1, _omitFieldNames ? '' : 'activity',
        subBuilder: Activity.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateActivityResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateActivityResponse copyWith(
          void Function(CreateActivityResponse) updates) =>
      super.copyWith((message) => updates(message as CreateActivityResponse))
          as CreateActivityResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateActivityResponse() / CreateActivityResponse.new instead')
  static CreateActivityResponse create() => CreateActivityResponse._();
  static $pb.GeneratedMessage $_createMessage() => CreateActivityResponse._();
  @$core.override
  CreateActivityResponse createEmptyInstance() => CreateActivityResponse._();
  @$core.pragma('dart2js:noInline')
  static CreateActivityResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateActivityResponse>(
          CreateActivityResponse.$_createMessage);
  static CreateActivityResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Activity get activity => $_getN(0);
  @$pb.TagNumber(1)
  set activity(Activity value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasActivity() => $_has(0);
  @$pb.TagNumber(1)
  void clearActivity() => $_clearField(1);
  @$pb.TagNumber(1)
  Activity ensureActivity() => $_ensure(0);
}

class GetActivityRankingRequest extends $pb.GeneratedMessage {
  factory GetActivityRankingRequest({
    $core.String? activityId,
    $core.String? period,
    $core.String? anchor,
    $core.String? aggregation,
  }) {
    final result = GetActivityRankingRequest._();
    if (activityId != null) result.activityId = activityId;
    if (period != null) result.period = period;
    if (anchor != null) result.anchor = anchor;
    if (aggregation != null) result.aggregation = aggregation;
    return result;
  }

  GetActivityRankingRequest._();

  factory GetActivityRankingRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetActivityRankingRequest()..mergeFromBuffer(data, registry);
  factory GetActivityRankingRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetActivityRankingRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetActivityRankingRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: GetActivityRankingRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'activityId')
    ..aOS(2, _omitFieldNames ? '' : 'period')
    ..aOS(3, _omitFieldNames ? '' : 'anchor')
    ..aOS(4, _omitFieldNames ? '' : 'aggregation')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetActivityRankingRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetActivityRankingRequest copyWith(
          void Function(GetActivityRankingRequest) updates) =>
      super.copyWith((message) => updates(message as GetActivityRankingRequest))
          as GetActivityRankingRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetActivityRankingRequest() / GetActivityRankingRequest.new instead')
  static GetActivityRankingRequest create() => GetActivityRankingRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetActivityRankingRequest._();
  @$core.override
  GetActivityRankingRequest createEmptyInstance() =>
      GetActivityRankingRequest._();
  @$core.pragma('dart2js:noInline')
  static GetActivityRankingRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetActivityRankingRequest>(
          GetActivityRankingRequest.$_createMessage);
  static GetActivityRankingRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get activityId => $_getSZ(0);
  @$pb.TagNumber(1)
  set activityId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasActivityId() => $_has(0);
  @$pb.TagNumber(1)
  void clearActivityId() => $_clearField(1);

  /// day, week, month or year.
  @$pb.TagNumber(2)
  $core.String get period => $_getSZ(1);
  @$pb.TagNumber(2)
  set period($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPeriod() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeriod() => $_clearField(2);

  /// Any date in the period, as YYYY-MM-DD.
  @$pb.TagNumber(3)
  $core.String get anchor => $_getSZ(2);
  @$pb.TagNumber(3)
  set anchor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAnchor() => $_has(2);
  @$pb.TagNumber(3)
  void clearAnchor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get aggregation => $_getSZ(3);
  @$pb.TagNumber(4)
  set aggregation($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAggregation() => $_has(3);
  @$pb.TagNumber(4)
  void clearAggregation() => $_clearField(4);
}

class GetActivityRankingResponse extends $pb.GeneratedMessage {
  factory GetActivityRankingResponse({
    $0.Timestamp? periodStart,
    $0.Timestamp? periodEnd,
    $core.String? aggregation,
    $core.String? better,
    RankingScope? world,
    RankingScope? country,
    RankingScope? town,
  }) {
    final result = GetActivityRankingResponse._();
    if (periodStart != null) result.periodStart = periodStart;
    if (periodEnd != null) result.periodEnd = periodEnd;
    if (aggregation != null) result.aggregation = aggregation;
    if (better != null) result.better = better;
    if (world != null) result.world = world;
    if (country != null) result.country = country;
    if (town != null) result.town = town;
    return result;
  }

  GetActivityRankingResponse._();

  factory GetActivityRankingResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetActivityRankingResponse()..mergeFromBuffer(data, registry);
  factory GetActivityRankingResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetActivityRankingResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetActivityRankingResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'daymark.v1'),
      createEmptyInstance: GetActivityRankingResponse.$_createMessage)
    ..aOM<$0.Timestamp>(1, _omitFieldNames ? '' : 'periodStart',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOM<$0.Timestamp>(2, _omitFieldNames ? '' : 'periodEnd',
        subBuilder: $0.Timestamp.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'aggregation')
    ..aOS(4, _omitFieldNames ? '' : 'better')
    ..aOM<RankingScope>(5, _omitFieldNames ? '' : 'world',
        subBuilder: RankingScope.$_createMessage)
    ..aOM<RankingScope>(6, _omitFieldNames ? '' : 'country',
        subBuilder: RankingScope.$_createMessage)
    ..aOM<RankingScope>(7, _omitFieldNames ? '' : 'town',
        subBuilder: RankingScope.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetActivityRankingResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetActivityRankingResponse copyWith(
          void Function(GetActivityRankingResponse) updates) =>
      super.copyWith(
              (message) => updates(message as GetActivityRankingResponse))
          as GetActivityRankingResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use GetActivityRankingResponse() / GetActivityRankingResponse.new instead')
  static GetActivityRankingResponse create() => GetActivityRankingResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      GetActivityRankingResponse._();
  @$core.override
  GetActivityRankingResponse createEmptyInstance() =>
      GetActivityRankingResponse._();
  @$core.pragma('dart2js:noInline')
  static GetActivityRankingResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GetActivityRankingResponse>(
          GetActivityRankingResponse.$_createMessage);
  static GetActivityRankingResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $0.Timestamp get periodStart => $_getN(0);
  @$pb.TagNumber(1)
  set periodStart($0.Timestamp value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasPeriodStart() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeriodStart() => $_clearField(1);
  @$pb.TagNumber(1)
  $0.Timestamp ensurePeriodStart() => $_ensure(0);

  @$pb.TagNumber(2)
  $0.Timestamp get periodEnd => $_getN(1);
  @$pb.TagNumber(2)
  set periodEnd($0.Timestamp value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPeriodEnd() => $_has(1);
  @$pb.TagNumber(2)
  void clearPeriodEnd() => $_clearField(2);
  @$pb.TagNumber(2)
  $0.Timestamp ensurePeriodEnd() => $_ensure(1);

  @$pb.TagNumber(3)
  $core.String get aggregation => $_getSZ(2);
  @$pb.TagNumber(3)
  set aggregation($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAggregation() => $_has(2);
  @$pb.TagNumber(3)
  void clearAggregation() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get better => $_getSZ(3);
  @$pb.TagNumber(4)
  set better($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBetter() => $_has(3);
  @$pb.TagNumber(4)
  void clearBetter() => $_clearField(4);

  @$pb.TagNumber(5)
  RankingScope get world => $_getN(4);
  @$pb.TagNumber(5)
  set world(RankingScope value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasWorld() => $_has(4);
  @$pb.TagNumber(5)
  void clearWorld() => $_clearField(5);
  @$pb.TagNumber(5)
  RankingScope ensureWorld() => $_ensure(4);

  /// Unset when the caller has no place in the period.
  @$pb.TagNumber(6)
  RankingScope get country => $_getN(5);
  @$pb.TagNumber(6)
  set country(RankingScope value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasCountry() => $_has(5);
  @$pb.TagNumber(6)
  void clearCountry() => $_clearField(6);
  @$pb.TagNumber(6)
  RankingScope ensureCountry() => $_ensure(5);

  @$pb.TagNumber(7)
  RankingScope get town => $_getN(6);
  @$pb.TagNumber(7)
  set town(RankingScope value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasTown() => $_has(6);
  @$pb.TagNumber(7)
  void clearTown() => $_clearField(7);
  @$pb.TagNumber(7)
  RankingScope ensureTown() => $_ensure(6);
}

/// DaymarkService syncs tracks, entries and memberships for the caller.
///
/// The caller is always the profile in the access token; no request names it.
/// Ids are UUIDs generated on the device, so every write can be retried.
///
/// Field names match the columns and JSON keys of the SQL functions in
/// apps/default/migrations: rows are converted with protojson, not by hand.
class DaymarkServiceApi {
  final $pb.RpcClient _client;

  DaymarkServiceApi(this._client);

  /// Creates or updates the caller's own profile mirror.
  $async.Future<UpsertProfileResponse> upsertProfile(
          $pb.ClientContext? ctx, UpsertProfileRequest request) =>
      _client.invoke<UpsertProfileResponse>(ctx, 'DaymarkService',
          'UpsertProfile', request, UpsertProfileResponse());

  /// Applies the track if its version is newer; returns the server's row.
  $async.Future<PushTrackResponse> pushTrack(
          $pb.ClientContext? ctx, PushTrackRequest request) =>
      _client.invoke<PushTrackResponse>(
          ctx, 'DaymarkService', 'PushTrack', request, PushTrackResponse());

  /// Applies the entry if its revision is newer; returns the server's row.
  $async.Future<PushEntryResponse> pushEntry(
          $pb.ClientContext? ctx, PushEntryRequest request) =>
      _client.invoke<PushEntryResponse>(
          ctx, 'DaymarkService', 'PushEntry', request, PushEntryResponse());

  /// Stores where one of the caller's entries was recorded. Private.
  $async.Future<PushEntryPlaceResponse> pushEntryPlace(
          $pb.ClientContext? ctx, PushEntryPlaceRequest request) =>
      _client.invoke<PushEntryPlaceResponse>(ctx, 'DaymarkService',
          'PushEntryPlace', request, PushEntryPlaceResponse());

  /// Follows a public track.
  $async.Future<FollowTrackResponse> followTrack(
          $pb.ClientContext? ctx, FollowTrackRequest request) =>
      _client.invoke<FollowTrackResponse>(
          ctx, 'DaymarkService', 'FollowTrack', request, FollowTrackResponse());

  /// Ends the caller's membership of a track.
  $async.Future<LeaveTrackResponse> leaveTrack(
          $pb.ClientContext? ctx, LeaveTrackRequest request) =>
      _client.invoke<LeaveTrackResponse>(
          ctx, 'DaymarkService', 'LeaveTrack', request, LeaveTrackResponse());
  $async.Future<SetNotificationsResponse> setNotifications(
          $pb.ClientContext? ctx, SetNotificationsRequest request) =>
      _client.invoke<SetNotificationsResponse>(ctx, 'DaymarkService',
          'SetNotifications', request, SetNotificationsResponse());

  /// Adds a person to a track the caller owns.
  $async.Future<AddMemberResponse> addMember(
          $pb.ClientContext? ctx, AddMemberRequest request) =>
      _client.invoke<AddMemberResponse>(
          ctx, 'DaymarkService', 'AddMember', request, AddMemberResponse());
  $async.Future<CreateInvitationResponse> createInvitation(
          $pb.ClientContext? ctx, CreateInvitationRequest request) =>
      _client.invoke<CreateInvitationResponse>(ctx, 'DaymarkService',
          'CreateInvitation', request, CreateInvitationResponse());

  /// What a share link invites the caller to, before they accept it.
  $async.Future<PreviewInvitationResponse> previewInvitation(
          $pb.ClientContext? ctx, PreviewInvitationRequest request) =>
      _client.invoke<PreviewInvitationResponse>(ctx, 'DaymarkService',
          'PreviewInvitation', request, PreviewInvitationResponse());
  $async.Future<RedeemInvitationResponse> redeemInvitation(
          $pb.ClientContext? ctx, RedeemInvitationRequest request) =>
      _client.invoke<RedeemInvitationResponse>(ctx, 'DaymarkService',
          'RedeemInvitation', request, RedeemInvitationResponse());

  /// Everything the caller can see that changed since a previous server_time.
  $async.Future<PullChangesResponse> pullChanges(
          $pb.ClientContext? ctx, PullChangesRequest request) =>
      _client.invoke<PullChangesResponse>(
          ctx, 'DaymarkService', 'PullChanges', request, PullChangesResponse());
  $async.Future<DiscoverTracksResponse> discoverTracks(
          $pb.ClientContext? ctx, DiscoverTracksRequest request) =>
      _client.invoke<DiscoverTracksResponse>(ctx, 'DaymarkService',
          'DiscoverTracks', request, DiscoverTracksResponse());
  $async.Future<SearchPeopleResponse> searchPeople(
          $pb.ClientContext? ctx, SearchPeopleRequest request) =>
      _client.invoke<SearchPeopleResponse>(ctx, 'DaymarkService',
          'SearchPeople', request, SearchPeopleResponse());

  /// Keeps the caller and a person apart, in both directions, or undoes it.
  $async.Future<SetBlockedResponse> setBlocked(
          $pb.ClientContext? ctx, SetBlockedRequest request) =>
      _client.invoke<SetBlockedResponse>(
          ctx, 'DaymarkService', 'SetBlocked', request, SetBlockedResponse());

  /// Tells the operators about a track, an entry or a person.
  $async.Future<ReportResponse> report(
          $pb.ClientContext? ctx, ReportRequest request) =>
      _client.invoke<ReportResponse>(
          ctx, 'DaymarkService', 'Report', request, ReportResponse());

  /// Erases part of the caller's data and keeps the account.
  $async.Future<DeleteDataResponse> deleteData(
          $pb.ClientContext? ctx, DeleteDataRequest request) =>
      _client.invoke<DeleteDataResponse>(
          ctx, 'DaymarkService', 'DeleteData', request, DeleteDataResponse());

  /// Erases all the caller's data at once, and tells other phones to drop their
  /// copies. The Stawi account is separate and stays.
  $async.Future<DeleteAccountResponse> deleteAccount(
          $pb.ClientContext? ctx, DeleteAccountRequest request) =>
      _client.invoke<DeleteAccountResponse>(ctx, 'DaymarkService',
          'DeleteAccount', request, DeleteAccountResponse());

  /// Creates a community activity, or returns the existing one by name.
  $async.Future<CreateActivityResponse> createActivity(
          $pb.ClientContext? ctx, CreateActivityRequest request) =>
      _client.invoke<CreateActivityResponse>(ctx, 'DaymarkService',
          'CreateActivity', request, CreateActivityResponse());
  $async.Future<GetActivityRankingResponse> getActivityRanking(
          $pb.ClientContext? ctx, GetActivityRankingRequest request) =>
      _client.invoke<GetActivityRankingResponse>(ctx, 'DaymarkService',
          'GetActivityRanking', request, GetActivityRankingResponse());
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
