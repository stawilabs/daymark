// This is a generated file - do not edit.
//
// Generated from daymark/v1/daymark.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

import 'package:protobuf/well_known_types/google/protobuf/timestamp.pbjson.dart'
    as $0;

@$core.Deprecated('Use errorInfoDescriptor instead')
const ErrorInfo$json = {
  '1': 'ErrorInfo',
  '2': [
    {'1': 'reason', '3': 1, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `ErrorInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List errorInfoDescriptor =
    $convert.base64Decode('CglFcnJvckluZm8SFgoGcmVhc29uGAEgASgJUgZyZWFzb24=');

@$core.Deprecated('Use profileDescriptor instead')
const Profile$json = {
  '1': 'Profile',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {
      '1': 'username',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'username',
      '17': true
    },
    {
      '1': 'display_name',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'displayName',
      '17': true
    },
    {
      '1': 'avatar_url',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'avatarUrl',
      '17': true
    },
    {
      '1': 'in_rankings',
      '3': 5,
      '4': 1,
      '5': 8,
      '9': 3,
      '10': 'inRankings',
      '17': true
    },
  ],
  '8': [
    {'1': '_username'},
    {'1': '_display_name'},
    {'1': '_avatar_url'},
    {'1': '_in_rankings'},
  ],
};

/// Descriptor for `Profile`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List profileDescriptor = $convert.base64Decode(
    'CgdQcm9maWxlEg4KAmlkGAEgASgJUgJpZBIfCgh1c2VybmFtZRgCIAEoCUgAUgh1c2VybmFtZY'
    'gBARImCgxkaXNwbGF5X25hbWUYAyABKAlIAVILZGlzcGxheU5hbWWIAQESIgoKYXZhdGFyX3Vy'
    'bBgEIAEoCUgCUglhdmF0YXJVcmyIAQESJAoLaW5fcmFua2luZ3MYBSABKAhIA1IKaW5SYW5raW'
    '5nc4gBAUILCglfdXNlcm5hbWVCDwoNX2Rpc3BsYXlfbmFtZUINCgtfYXZhdGFyX3VybEIOCgxf'
    'aW5fcmFua2luZ3M=');

@$core.Deprecated('Use trackDescriptor instead')
const Track$json = {
  '1': 'Track',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'owner_id', '3': 2, '4': 1, '5': 9, '10': 'ownerId'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 4, '4': 1, '5': 9, '10': 'description'},
    {'1': 'value_type', '3': 5, '4': 1, '5': 9, '10': 'valueType'},
    {'1': 'unit', '3': 6, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'frequency', '3': 7, '4': 1, '5': 9, '10': 'frequency'},
    {'1': 'visibility', '3': 8, '4': 1, '5': 9, '10': 'visibility'},
    {'1': 'aggregation', '3': 9, '4': 1, '5': 9, '10': 'aggregation'},
    {'1': 'version', '3': 10, '4': 1, '5': 5, '10': 'version'},
    {
      '1': 'created_at',
      '3': 11,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
    {
      '1': 'updated_at',
      '3': 12,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'updatedAt'
    },
    {
      '1': 'deleted_at',
      '3': 13,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'deletedAt'
    },
    {
      '1': 'activity_id',
      '3': 14,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'activityId',
      '17': true
    },
    {
      '1': 'in_rankings',
      '3': 15,
      '4': 1,
      '5': 8,
      '9': 1,
      '10': 'inRankings',
      '17': true
    },
  ],
  '8': [
    {'1': '_activity_id'},
    {'1': '_in_rankings'},
  ],
};

/// Descriptor for `Track`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List trackDescriptor = $convert.base64Decode(
    'CgVUcmFjaxIOCgJpZBgBIAEoCVICaWQSGQoIb3duZXJfaWQYAiABKAlSB293bmVySWQSEgoEbm'
    'FtZRgDIAEoCVIEbmFtZRIgCgtkZXNjcmlwdGlvbhgEIAEoCVILZGVzY3JpcHRpb24SHQoKdmFs'
    'dWVfdHlwZRgFIAEoCVIJdmFsdWVUeXBlEhIKBHVuaXQYBiABKAlSBHVuaXQSHAoJZnJlcXVlbm'
    'N5GAcgASgJUglmcmVxdWVuY3kSHgoKdmlzaWJpbGl0eRgIIAEoCVIKdmlzaWJpbGl0eRIgCgth'
    'Z2dyZWdhdGlvbhgJIAEoCVILYWdncmVnYXRpb24SGAoHdmVyc2lvbhgKIAEoBVIHdmVyc2lvbh'
    'I5CgpjcmVhdGVkX2F0GAsgASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJY3JlYXRl'
    'ZEF0EjkKCnVwZGF0ZWRfYXQYDCABKAsyGi5nb29nbGUucHJvdG9idWYuVGltZXN0YW1wUgl1cG'
    'RhdGVkQXQSOQoKZGVsZXRlZF9hdBgNIAEoCzIaLmdvb2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBS'
    'CWRlbGV0ZWRBdBIkCgthY3Rpdml0eV9pZBgOIAEoCUgAUgphY3Rpdml0eUlkiAEBEiQKC2luX3'
    'JhbmtpbmdzGA8gASgISAFSCmluUmFua2luZ3OIAQFCDgoMX2FjdGl2aXR5X2lkQg4KDF9pbl9y'
    'YW5raW5ncw==');

@$core.Deprecated('Use entryDescriptor instead')
const Entry$json = {
  '1': 'Entry',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'track_id', '3': 2, '4': 1, '5': 9, '10': 'trackId'},
    {'1': 'recorded_by', '3': 3, '4': 1, '5': 9, '10': 'recordedBy'},
    {'1': 'value', '3': 4, '4': 1, '5': 1, '10': 'value'},
    {'1': 'note', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'note', '17': true},
    {
      '1': 'recorded_at',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'recordedAt'
    },
    {'1': 'revision', '3': 7, '4': 1, '5': 5, '10': 'revision'},
    {
      '1': 'created_at',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
    {
      '1': 'updated_at',
      '3': 9,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'updatedAt'
    },
    {
      '1': 'deleted_at',
      '3': 10,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'deletedAt'
    },
  ],
  '8': [
    {'1': '_note'},
  ],
};

/// Descriptor for `Entry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List entryDescriptor = $convert.base64Decode(
    'CgVFbnRyeRIOCgJpZBgBIAEoCVICaWQSGQoIdHJhY2tfaWQYAiABKAlSB3RyYWNrSWQSHwoLcm'
    'Vjb3JkZWRfYnkYAyABKAlSCnJlY29yZGVkQnkSFAoFdmFsdWUYBCABKAFSBXZhbHVlEhcKBG5v'
    'dGUYBSABKAlIAFIEbm90ZYgBARI7CgtyZWNvcmRlZF9hdBgGIAEoCzIaLmdvb2dsZS5wcm90b2'
    'J1Zi5UaW1lc3RhbXBSCnJlY29yZGVkQXQSGgoIcmV2aXNpb24YByABKAVSCHJldmlzaW9uEjkK'
    'CmNyZWF0ZWRfYXQYCCABKAsyGi5nb29nbGUucHJvdG9idWYuVGltZXN0YW1wUgljcmVhdGVkQX'
    'QSOQoKdXBkYXRlZF9hdBgJIAEoCzIaLmdvb2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSCXVwZGF0'
    'ZWRBdBI5CgpkZWxldGVkX2F0GAogASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJZG'
    'VsZXRlZEF0QgcKBV9ub3Rl');

@$core.Deprecated('Use memberDescriptor instead')
const Member$json = {
  '1': 'Member',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 9, '10': 'userId'},
    {'1': 'role', '3': 3, '4': 1, '5': 9, '10': 'role'},
    {
      '1': 'notification_enabled',
      '3': 4,
      '4': 1,
      '5': 8,
      '10': 'notificationEnabled'
    },
    {
      '1': 'created_at',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
    {
      '1': 'deleted_at',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'deletedAt'
    },
  ],
};

/// Descriptor for `Member`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memberDescriptor = $convert.base64Decode(
    'CgZNZW1iZXISGQoIdHJhY2tfaWQYASABKAlSB3RyYWNrSWQSFwoHdXNlcl9pZBgCIAEoCVIGdX'
    'NlcklkEhIKBHJvbGUYAyABKAlSBHJvbGUSMQoUbm90aWZpY2F0aW9uX2VuYWJsZWQYBCABKAhS'
    'E25vdGlmaWNhdGlvbkVuYWJsZWQSOQoKY3JlYXRlZF9hdBgFIAEoCzIaLmdvb2dsZS5wcm90b2'
    'J1Zi5UaW1lc3RhbXBSCWNyZWF0ZWRBdBI5CgpkZWxldGVkX2F0GAYgASgLMhouZ29vZ2xlLnBy'
    'b3RvYnVmLlRpbWVzdGFtcFIJZGVsZXRlZEF0');

@$core.Deprecated('Use activityDescriptor instead')
const Activity$json = {
  '1': 'Activity',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'name_key', '3': 3, '4': 1, '5': 9, '10': 'nameKey'},
    {'1': 'value_type', '3': 4, '4': 1, '5': 9, '10': 'valueType'},
    {'1': 'unit', '3': 5, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'aggregations', '3': 6, '4': 3, '5': 9, '10': 'aggregations'},
    {'1': 'better', '3': 7, '4': 1, '5': 9, '10': 'better'},
    {'1': 'status', '3': 8, '4': 1, '5': 9, '10': 'status'},
    {
      '1': 'merged_into',
      '3': 9,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'mergedInto',
      '17': true
    },
    {
      '1': 'created_at',
      '3': 10,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'createdAt'
    },
  ],
  '8': [
    {'1': '_merged_into'},
  ],
};

/// Descriptor for `Activity`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List activityDescriptor = $convert.base64Decode(
    'CghBY3Rpdml0eRIOCgJpZBgBIAEoCVICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRIZCghuYW1lX2'
    'tleRgDIAEoCVIHbmFtZUtleRIdCgp2YWx1ZV90eXBlGAQgASgJUgl2YWx1ZVR5cGUSEgoEdW5p'
    'dBgFIAEoCVIEdW5pdBIiCgxhZ2dyZWdhdGlvbnMYBiADKAlSDGFnZ3JlZ2F0aW9ucxIWCgZiZX'
    'R0ZXIYByABKAlSBmJldHRlchIWCgZzdGF0dXMYCCABKAlSBnN0YXR1cxIkCgttZXJnZWRfaW50'
    'bxgJIAEoCUgAUgptZXJnZWRJbnRviAEBEjkKCmNyZWF0ZWRfYXQYCiABKAsyGi5nb29nbGUucH'
    'JvdG9idWYuVGltZXN0YW1wUgljcmVhdGVkQXRCDgoMX21lcmdlZF9pbnRv');

@$core.Deprecated('Use entryPlaceDescriptor instead')
const EntryPlace$json = {
  '1': 'EntryPlace',
  '2': [
    {'1': 'entry_id', '3': 1, '4': 1, '5': 9, '10': 'entryId'},
    {'1': 'profile_id', '3': 2, '4': 1, '5': 9, '10': 'profileId'},
    {
      '1': 'country_code',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'countryCode',
      '17': true
    },
    {'1': 'town', '3': 4, '4': 1, '5': 9, '9': 1, '10': 'town', '17': true},
    {
      '1': 'captured_at',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'capturedAt'
    },
  ],
  '8': [
    {'1': '_country_code'},
    {'1': '_town'},
  ],
};

/// Descriptor for `EntryPlace`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List entryPlaceDescriptor = $convert.base64Decode(
    'CgpFbnRyeVBsYWNlEhkKCGVudHJ5X2lkGAEgASgJUgdlbnRyeUlkEh0KCnByb2ZpbGVfaWQYAi'
    'ABKAlSCXByb2ZpbGVJZBImCgxjb3VudHJ5X2NvZGUYAyABKAlIAFILY291bnRyeUNvZGWIAQES'
    'FwoEdG93bhgEIAEoCUgBUgR0b3duiAEBEjsKC2NhcHR1cmVkX2F0GAUgASgLMhouZ29vZ2xlLn'
    'Byb3RvYnVmLlRpbWVzdGFtcFIKY2FwdHVyZWRBdEIPCg1fY291bnRyeV9jb2RlQgcKBV90b3du');

@$core.Deprecated('Use discoveredTrackDescriptor instead')
const DiscoveredTrack$json = {
  '1': 'DiscoveredTrack',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'owner_id', '3': 2, '4': 1, '5': 9, '10': 'ownerId'},
    {
      '1': 'owner_name',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'ownerName',
      '17': true
    },
    {
      '1': 'owner_username',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'ownerUsername',
      '17': true
    },
    {'1': 'name', '3': 5, '4': 1, '5': 9, '10': 'name'},
    {'1': 'description', '3': 6, '4': 1, '5': 9, '10': 'description'},
    {'1': 'value_type', '3': 7, '4': 1, '5': 9, '10': 'valueType'},
    {'1': 'unit', '3': 8, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'frequency', '3': 9, '4': 1, '5': 9, '10': 'frequency'},
    {'1': 'aggregation', '3': 10, '4': 1, '5': 9, '10': 'aggregation'},
    {'1': 'follower_count', '3': 11, '4': 1, '5': 5, '10': 'followerCount'},
    {
      '1': 'last_entry_at',
      '3': 12,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'lastEntryAt'
    },
  ],
  '8': [
    {'1': '_owner_name'},
    {'1': '_owner_username'},
  ],
};

/// Descriptor for `DiscoveredTrack`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List discoveredTrackDescriptor = $convert.base64Decode(
    'Cg9EaXNjb3ZlcmVkVHJhY2sSDgoCaWQYASABKAlSAmlkEhkKCG93bmVyX2lkGAIgASgJUgdvd2'
    '5lcklkEiIKCm93bmVyX25hbWUYAyABKAlIAFIJb3duZXJOYW1liAEBEioKDm93bmVyX3VzZXJu'
    'YW1lGAQgASgJSAFSDW93bmVyVXNlcm5hbWWIAQESEgoEbmFtZRgFIAEoCVIEbmFtZRIgCgtkZX'
    'NjcmlwdGlvbhgGIAEoCVILZGVzY3JpcHRpb24SHQoKdmFsdWVfdHlwZRgHIAEoCVIJdmFsdWVU'
    'eXBlEhIKBHVuaXQYCCABKAlSBHVuaXQSHAoJZnJlcXVlbmN5GAkgASgJUglmcmVxdWVuY3kSIA'
    'oLYWdncmVnYXRpb24YCiABKAlSC2FnZ3JlZ2F0aW9uEiUKDmZvbGxvd2VyX2NvdW50GAsgASgF'
    'Ug1mb2xsb3dlckNvdW50Ej4KDWxhc3RfZW50cnlfYXQYDCABKAsyGi5nb29nbGUucHJvdG9idW'
    'YuVGltZXN0YW1wUgtsYXN0RW50cnlBdEINCgtfb3duZXJfbmFtZUIRCg9fb3duZXJfdXNlcm5h'
    'bWU=');

@$core.Deprecated('Use rankingScopeDescriptor instead')
const RankingScope$json = {
  '1': 'RankingScope',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'name', '17': true},
    {'1': 'participants', '3': 2, '4': 1, '5': 5, '10': 'participants'},
    {
      '1': 'my_value',
      '3': 3,
      '4': 1,
      '5': 1,
      '9': 1,
      '10': 'myValue',
      '17': true
    },
    {
      '1': 'my_rank',
      '3': 4,
      '4': 1,
      '5': 5,
      '9': 2,
      '10': 'myRank',
      '17': true
    },
    {
      '1': 'top_value',
      '3': 5,
      '4': 1,
      '5': 1,
      '9': 3,
      '10': 'topValue',
      '17': true
    },
    {'1': 'median', '3': 6, '4': 1, '5': 1, '9': 4, '10': 'median', '17': true},
    {
      '1': 'below_share',
      '3': 7,
      '4': 1,
      '5': 1,
      '9': 5,
      '10': 'belowShare',
      '17': true
    },
  ],
  '8': [
    {'1': '_name'},
    {'1': '_my_value'},
    {'1': '_my_rank'},
    {'1': '_top_value'},
    {'1': '_median'},
    {'1': '_below_share'},
  ],
};

/// Descriptor for `RankingScope`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rankingScopeDescriptor = $convert.base64Decode(
    'CgxSYW5raW5nU2NvcGUSFwoEbmFtZRgBIAEoCUgAUgRuYW1liAEBEiIKDHBhcnRpY2lwYW50cx'
    'gCIAEoBVIMcGFydGljaXBhbnRzEh4KCG15X3ZhbHVlGAMgASgBSAFSB215VmFsdWWIAQESHAoH'
    'bXlfcmFuaxgEIAEoBUgCUgZteVJhbmuIAQESIAoJdG9wX3ZhbHVlGAUgASgBSANSCHRvcFZhbH'
    'VliAEBEhsKBm1lZGlhbhgGIAEoAUgEUgZtZWRpYW6IAQESJAoLYmVsb3dfc2hhcmUYByABKAFI'
    'BVIKYmVsb3dTaGFyZYgBAUIHCgVfbmFtZUILCglfbXlfdmFsdWVCCgoIX215X3JhbmtCDAoKX3'
    'RvcF92YWx1ZUIJCgdfbWVkaWFuQg4KDF9iZWxvd19zaGFyZQ==');

@$core.Deprecated('Use upsertProfileRequestDescriptor instead')
const UpsertProfileRequest$json = {
  '1': 'UpsertProfileRequest',
  '2': [
    {
      '1': 'profile',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.Profile',
      '10': 'profile'
    },
  ],
};

/// Descriptor for `UpsertProfileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List upsertProfileRequestDescriptor = $convert.base64Decode(
    'ChRVcHNlcnRQcm9maWxlUmVxdWVzdBItCgdwcm9maWxlGAEgASgLMhMuZGF5bWFyay52MS5Qcm'
    '9maWxlUgdwcm9maWxl');

@$core.Deprecated('Use upsertProfileResponseDescriptor instead')
const UpsertProfileResponse$json = {
  '1': 'UpsertProfileResponse',
};

/// Descriptor for `UpsertProfileResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List upsertProfileResponseDescriptor =
    $convert.base64Decode('ChVVcHNlcnRQcm9maWxlUmVzcG9uc2U=');

@$core.Deprecated('Use pushTrackRequestDescriptor instead')
const PushTrackRequest$json = {
  '1': 'PushTrackRequest',
  '2': [
    {
      '1': 'track',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.Track',
      '10': 'track'
    },
  ],
};

/// Descriptor for `PushTrackRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pushTrackRequestDescriptor = $convert.base64Decode(
    'ChBQdXNoVHJhY2tSZXF1ZXN0EicKBXRyYWNrGAEgASgLMhEuZGF5bWFyay52MS5UcmFja1IFdH'
    'JhY2s=');

@$core.Deprecated('Use pushTrackResponseDescriptor instead')
const PushTrackResponse$json = {
  '1': 'PushTrackResponse',
  '2': [
    {
      '1': 'track',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.Track',
      '10': 'track'
    },
  ],
};

/// Descriptor for `PushTrackResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pushTrackResponseDescriptor = $convert.base64Decode(
    'ChFQdXNoVHJhY2tSZXNwb25zZRInCgV0cmFjaxgBIAEoCzIRLmRheW1hcmsudjEuVHJhY2tSBX'
    'RyYWNr');

@$core.Deprecated('Use pushEntryRequestDescriptor instead')
const PushEntryRequest$json = {
  '1': 'PushEntryRequest',
  '2': [
    {
      '1': 'entry',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.Entry',
      '10': 'entry'
    },
  ],
};

/// Descriptor for `PushEntryRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pushEntryRequestDescriptor = $convert.base64Decode(
    'ChBQdXNoRW50cnlSZXF1ZXN0EicKBWVudHJ5GAEgASgLMhEuZGF5bWFyay52MS5FbnRyeVIFZW'
    '50cnk=');

@$core.Deprecated('Use pushEntryResponseDescriptor instead')
const PushEntryResponse$json = {
  '1': 'PushEntryResponse',
  '2': [
    {
      '1': 'entry',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.Entry',
      '10': 'entry'
    },
  ],
};

/// Descriptor for `PushEntryResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pushEntryResponseDescriptor = $convert.base64Decode(
    'ChFQdXNoRW50cnlSZXNwb25zZRInCgVlbnRyeRgBIAEoCzIRLmRheW1hcmsudjEuRW50cnlSBW'
    'VudHJ5');

@$core.Deprecated('Use pushEntryPlaceRequestDescriptor instead')
const PushEntryPlaceRequest$json = {
  '1': 'PushEntryPlaceRequest',
  '2': [
    {
      '1': 'place',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.EntryPlace',
      '10': 'place'
    },
  ],
};

/// Descriptor for `PushEntryPlaceRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pushEntryPlaceRequestDescriptor = $convert.base64Decode(
    'ChVQdXNoRW50cnlQbGFjZVJlcXVlc3QSLAoFcGxhY2UYASABKAsyFi5kYXltYXJrLnYxLkVudH'
    'J5UGxhY2VSBXBsYWNl');

@$core.Deprecated('Use pushEntryPlaceResponseDescriptor instead')
const PushEntryPlaceResponse$json = {
  '1': 'PushEntryPlaceResponse',
};

/// Descriptor for `PushEntryPlaceResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pushEntryPlaceResponseDescriptor =
    $convert.base64Decode('ChZQdXNoRW50cnlQbGFjZVJlc3BvbnNl');

@$core.Deprecated('Use followTrackRequestDescriptor instead')
const FollowTrackRequest$json = {
  '1': 'FollowTrackRequest',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
  ],
};

/// Descriptor for `FollowTrackRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List followTrackRequestDescriptor =
    $convert.base64Decode(
        'ChJGb2xsb3dUcmFja1JlcXVlc3QSGQoIdHJhY2tfaWQYASABKAlSB3RyYWNrSWQ=');

@$core.Deprecated('Use followTrackResponseDescriptor instead')
const FollowTrackResponse$json = {
  '1': 'FollowTrackResponse',
};

/// Descriptor for `FollowTrackResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List followTrackResponseDescriptor =
    $convert.base64Decode('ChNGb2xsb3dUcmFja1Jlc3BvbnNl');

@$core.Deprecated('Use leaveTrackRequestDescriptor instead')
const LeaveTrackRequest$json = {
  '1': 'LeaveTrackRequest',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
  ],
};

/// Descriptor for `LeaveTrackRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List leaveTrackRequestDescriptor = $convert.base64Decode(
    'ChFMZWF2ZVRyYWNrUmVxdWVzdBIZCgh0cmFja19pZBgBIAEoCVIHdHJhY2tJZA==');

@$core.Deprecated('Use leaveTrackResponseDescriptor instead')
const LeaveTrackResponse$json = {
  '1': 'LeaveTrackResponse',
};

/// Descriptor for `LeaveTrackResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List leaveTrackResponseDescriptor =
    $convert.base64Decode('ChJMZWF2ZVRyYWNrUmVzcG9uc2U=');

@$core.Deprecated('Use setNotificationsRequestDescriptor instead')
const SetNotificationsRequest$json = {
  '1': 'SetNotificationsRequest',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
    {'1': 'enabled', '3': 2, '4': 1, '5': 8, '10': 'enabled'},
  ],
};

/// Descriptor for `SetNotificationsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setNotificationsRequestDescriptor =
    $convert.base64Decode(
        'ChdTZXROb3RpZmljYXRpb25zUmVxdWVzdBIZCgh0cmFja19pZBgBIAEoCVIHdHJhY2tJZBIYCg'
        'dlbmFibGVkGAIgASgIUgdlbmFibGVk');

@$core.Deprecated('Use setNotificationsResponseDescriptor instead')
const SetNotificationsResponse$json = {
  '1': 'SetNotificationsResponse',
};

/// Descriptor for `SetNotificationsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setNotificationsResponseDescriptor =
    $convert.base64Decode('ChhTZXROb3RpZmljYXRpb25zUmVzcG9uc2U=');

@$core.Deprecated('Use addMemberRequestDescriptor instead')
const AddMemberRequest$json = {
  '1': 'AddMemberRequest',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
    {'1': 'user_id', '3': 2, '4': 1, '5': 9, '10': 'userId'},
    {'1': 'role', '3': 3, '4': 1, '5': 9, '10': 'role'},
  ],
};

/// Descriptor for `AddMemberRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List addMemberRequestDescriptor = $convert.base64Decode(
    'ChBBZGRNZW1iZXJSZXF1ZXN0EhkKCHRyYWNrX2lkGAEgASgJUgd0cmFja0lkEhcKB3VzZXJfaW'
    'QYAiABKAlSBnVzZXJJZBISCgRyb2xlGAMgASgJUgRyb2xl');

@$core.Deprecated('Use addMemberResponseDescriptor instead')
const AddMemberResponse$json = {
  '1': 'AddMemberResponse',
};

/// Descriptor for `AddMemberResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List addMemberResponseDescriptor =
    $convert.base64Decode('ChFBZGRNZW1iZXJSZXNwb25zZQ==');

@$core.Deprecated('Use createInvitationRequestDescriptor instead')
const CreateInvitationRequest$json = {
  '1': 'CreateInvitationRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'track_id', '3': 2, '4': 1, '5': 9, '10': 'trackId'},
    {'1': 'invite_code', '3': 3, '4': 1, '5': 9, '10': 'inviteCode'},
    {'1': 'role', '3': 4, '4': 1, '5': 9, '10': 'role'},
    {
      '1': 'expires_at',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'expiresAt'
    },
  ],
};

/// Descriptor for `CreateInvitationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createInvitationRequestDescriptor = $convert.base64Decode(
    'ChdDcmVhdGVJbnZpdGF0aW9uUmVxdWVzdBIOCgJpZBgBIAEoCVICaWQSGQoIdHJhY2tfaWQYAi'
    'ABKAlSB3RyYWNrSWQSHwoLaW52aXRlX2NvZGUYAyABKAlSCmludml0ZUNvZGUSEgoEcm9sZRgE'
    'IAEoCVIEcm9sZRI5CgpleHBpcmVzX2F0GAUgASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdG'
    'FtcFIJZXhwaXJlc0F0');

@$core.Deprecated('Use createInvitationResponseDescriptor instead')
const CreateInvitationResponse$json = {
  '1': 'CreateInvitationResponse',
};

/// Descriptor for `CreateInvitationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createInvitationResponseDescriptor =
    $convert.base64Decode('ChhDcmVhdGVJbnZpdGF0aW9uUmVzcG9uc2U=');

@$core.Deprecated('Use previewInvitationRequestDescriptor instead')
const PreviewInvitationRequest$json = {
  '1': 'PreviewInvitationRequest',
  '2': [
    {'1': 'invite_code', '3': 1, '4': 1, '5': 9, '10': 'inviteCode'},
  ],
};

/// Descriptor for `PreviewInvitationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List previewInvitationRequestDescriptor =
    $convert.base64Decode(
        'ChhQcmV2aWV3SW52aXRhdGlvblJlcXVlc3QSHwoLaW52aXRlX2NvZGUYASABKAlSCmludml0ZU'
        'NvZGU=');

@$core.Deprecated('Use previewInvitationResponseDescriptor instead')
const PreviewInvitationResponse$json = {
  '1': 'PreviewInvitationResponse',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
    {'1': 'track_name', '3': 2, '4': 1, '5': 9, '10': 'trackName'},
    {'1': 'owner_id', '3': 3, '4': 1, '5': 9, '10': 'ownerId'},
    {'1': 'owner_name', '3': 4, '4': 1, '5': 9, '10': 'ownerName'},
    {'1': 'owner_avatar_url', '3': 5, '4': 1, '5': 9, '10': 'ownerAvatarUrl'},
    {'1': 'role', '3': 6, '4': 1, '5': 9, '10': 'role'},
    {'1': 'joined', '3': 7, '4': 1, '5': 8, '10': 'joined'},
  ],
};

/// Descriptor for `PreviewInvitationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List previewInvitationResponseDescriptor = $convert.base64Decode(
    'ChlQcmV2aWV3SW52aXRhdGlvblJlc3BvbnNlEhkKCHRyYWNrX2lkGAEgASgJUgd0cmFja0lkEh'
    '0KCnRyYWNrX25hbWUYAiABKAlSCXRyYWNrTmFtZRIZCghvd25lcl9pZBgDIAEoCVIHb3duZXJJ'
    'ZBIdCgpvd25lcl9uYW1lGAQgASgJUglvd25lck5hbWUSKAoQb3duZXJfYXZhdGFyX3VybBgFIA'
    'EoCVIOb3duZXJBdmF0YXJVcmwSEgoEcm9sZRgGIAEoCVIEcm9sZRIWCgZqb2luZWQYByABKAhS'
    'BmpvaW5lZA==');

@$core.Deprecated('Use redeemInvitationRequestDescriptor instead')
const RedeemInvitationRequest$json = {
  '1': 'RedeemInvitationRequest',
  '2': [
    {'1': 'invite_code', '3': 1, '4': 1, '5': 9, '10': 'inviteCode'},
  ],
};

/// Descriptor for `RedeemInvitationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List redeemInvitationRequestDescriptor =
    $convert.base64Decode(
        'ChdSZWRlZW1JbnZpdGF0aW9uUmVxdWVzdBIfCgtpbnZpdGVfY29kZRgBIAEoCVIKaW52aXRlQ2'
        '9kZQ==');

@$core.Deprecated('Use redeemInvitationResponseDescriptor instead')
const RedeemInvitationResponse$json = {
  '1': 'RedeemInvitationResponse',
  '2': [
    {'1': 'track_id', '3': 1, '4': 1, '5': 9, '10': 'trackId'},
  ],
};

/// Descriptor for `RedeemInvitationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List redeemInvitationResponseDescriptor =
    $convert.base64Decode(
        'ChhSZWRlZW1JbnZpdGF0aW9uUmVzcG9uc2USGQoIdHJhY2tfaWQYASABKAlSB3RyYWNrSWQ=');

@$core.Deprecated('Use pullChangesRequestDescriptor instead')
const PullChangesRequest$json = {
  '1': 'PullChangesRequest',
  '2': [
    {
      '1': 'since',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'since'
    },
  ],
};

/// Descriptor for `PullChangesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pullChangesRequestDescriptor = $convert.base64Decode(
    'ChJQdWxsQ2hhbmdlc1JlcXVlc3QSMAoFc2luY2UYASABKAsyGi5nb29nbGUucHJvdG9idWYuVG'
    'ltZXN0YW1wUgVzaW5jZQ==');

@$core.Deprecated('Use pullChangesResponseDescriptor instead')
const PullChangesResponse$json = {
  '1': 'PullChangesResponse',
  '2': [
    {
      '1': 'server_time',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'serverTime'
    },
    {
      '1': 'tracks',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Track',
      '10': 'tracks'
    },
    {
      '1': 'members',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Member',
      '10': 'members'
    },
    {
      '1': 'entries',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Entry',
      '10': 'entries'
    },
    {
      '1': 'profiles',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Profile',
      '10': 'profiles'
    },
    {'1': 'revoked', '3': 6, '4': 3, '5': 9, '10': 'revoked'},
    {
      '1': 'activities',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Activity',
      '10': 'activities'
    },
    {
      '1': 'entry_places',
      '3': 8,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.EntryPlace',
      '10': 'entryPlaces'
    },
    {
      '1': 'blocked',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Profile',
      '10': 'blocked'
    },
  ],
};

/// Descriptor for `PullChangesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pullChangesResponseDescriptor = $convert.base64Decode(
    'ChNQdWxsQ2hhbmdlc1Jlc3BvbnNlEjsKC3NlcnZlcl90aW1lGAEgASgLMhouZ29vZ2xlLnByb3'
    'RvYnVmLlRpbWVzdGFtcFIKc2VydmVyVGltZRIpCgZ0cmFja3MYAiADKAsyES5kYXltYXJrLnYx'
    'LlRyYWNrUgZ0cmFja3MSLAoHbWVtYmVycxgDIAMoCzISLmRheW1hcmsudjEuTWVtYmVyUgdtZW'
    '1iZXJzEisKB2VudHJpZXMYBCADKAsyES5kYXltYXJrLnYxLkVudHJ5UgdlbnRyaWVzEi8KCHBy'
    'b2ZpbGVzGAUgAygLMhMuZGF5bWFyay52MS5Qcm9maWxlUghwcm9maWxlcxIYCgdyZXZva2VkGA'
    'YgAygJUgdyZXZva2VkEjQKCmFjdGl2aXRpZXMYByADKAsyFC5kYXltYXJrLnYxLkFjdGl2aXR5'
    'UgphY3Rpdml0aWVzEjkKDGVudHJ5X3BsYWNlcxgIIAMoCzIWLmRheW1hcmsudjEuRW50cnlQbG'
    'FjZVILZW50cnlQbGFjZXMSLQoHYmxvY2tlZBgJIAMoCzITLmRheW1hcmsudjEuUHJvZmlsZVIH'
    'YmxvY2tlZA==');

@$core.Deprecated('Use setBlockedRequestDescriptor instead')
const SetBlockedRequest$json = {
  '1': 'SetBlockedRequest',
  '2': [
    {'1': 'user_id', '3': 1, '4': 1, '5': 9, '10': 'userId'},
    {'1': 'blocked', '3': 2, '4': 1, '5': 8, '10': 'blocked'},
  ],
};

/// Descriptor for `SetBlockedRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setBlockedRequestDescriptor = $convert.base64Decode(
    'ChFTZXRCbG9ja2VkUmVxdWVzdBIXCgd1c2VyX2lkGAEgASgJUgZ1c2VySWQSGAoHYmxvY2tlZB'
    'gCIAEoCFIHYmxvY2tlZA==');

@$core.Deprecated('Use setBlockedResponseDescriptor instead')
const SetBlockedResponse$json = {
  '1': 'SetBlockedResponse',
};

/// Descriptor for `SetBlockedResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setBlockedResponseDescriptor =
    $convert.base64Decode('ChJTZXRCbG9ja2VkUmVzcG9uc2U=');

@$core.Deprecated('Use reportRequestDescriptor instead')
const ReportRequest$json = {
  '1': 'ReportRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {
      '1': 'track_id',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'trackId',
      '17': true
    },
    {
      '1': 'entry_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'entryId',
      '17': true
    },
    {
      '1': 'user_id',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'userId',
      '17': true
    },
    {'1': 'reason', '3': 5, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'details', '3': 6, '4': 1, '5': 9, '10': 'details'},
  ],
  '8': [
    {'1': '_track_id'},
    {'1': '_entry_id'},
    {'1': '_user_id'},
  ],
};

/// Descriptor for `ReportRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportRequestDescriptor = $convert.base64Decode(
    'Cg1SZXBvcnRSZXF1ZXN0Eg4KAmlkGAEgASgJUgJpZBIeCgh0cmFja19pZBgCIAEoCUgAUgd0cm'
    'Fja0lkiAEBEh4KCGVudHJ5X2lkGAMgASgJSAFSB2VudHJ5SWSIAQESHAoHdXNlcl9pZBgEIAEo'
    'CUgCUgZ1c2VySWSIAQESFgoGcmVhc29uGAUgASgJUgZyZWFzb24SGAoHZGV0YWlscxgGIAEoCV'
    'IHZGV0YWlsc0ILCglfdHJhY2tfaWRCCwoJX2VudHJ5X2lkQgoKCF91c2VyX2lk');

@$core.Deprecated('Use reportResponseDescriptor instead')
const ReportResponse$json = {
  '1': 'ReportResponse',
};

/// Descriptor for `ReportResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reportResponseDescriptor =
    $convert.base64Decode('Cg5SZXBvcnRSZXNwb25zZQ==');

@$core.Deprecated('Use deleteDataRequestDescriptor instead')
const DeleteDataRequest$json = {
  '1': 'DeleteDataRequest',
  '2': [
    {'1': 'what', '3': 1, '4': 1, '5': 9, '10': 'what'},
    {
      '1': 'track_id',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'trackId',
      '17': true
    },
    {
      '1': 'recorded_from',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'recordedFrom'
    },
    {
      '1': 'recorded_to',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'recordedTo'
    },
  ],
  '8': [
    {'1': '_track_id'},
  ],
};

/// Descriptor for `DeleteDataRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteDataRequestDescriptor = $convert.base64Decode(
    'ChFEZWxldGVEYXRhUmVxdWVzdBISCgR3aGF0GAEgASgJUgR3aGF0Eh4KCHRyYWNrX2lkGAIgAS'
    'gJSABSB3RyYWNrSWSIAQESPwoNcmVjb3JkZWRfZnJvbRgDIAEoCzIaLmdvb2dsZS5wcm90b2J1'
    'Zi5UaW1lc3RhbXBSDHJlY29yZGVkRnJvbRI7CgtyZWNvcmRlZF90bxgEIAEoCzIaLmdvb2dsZS'
    '5wcm90b2J1Zi5UaW1lc3RhbXBSCnJlY29yZGVkVG9CCwoJX3RyYWNrX2lk');

@$core.Deprecated('Use deleteDataResponseDescriptor instead')
const DeleteDataResponse$json = {
  '1': 'DeleteDataResponse',
  '2': [
    {'1': 'entries', '3': 1, '4': 1, '5': 5, '10': 'entries'},
  ],
};

/// Descriptor for `DeleteDataResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteDataResponseDescriptor =
    $convert.base64Decode(
        'ChJEZWxldGVEYXRhUmVzcG9uc2USGAoHZW50cmllcxgBIAEoBVIHZW50cmllcw==');

@$core.Deprecated('Use deleteAccountRequestDescriptor instead')
const DeleteAccountRequest$json = {
  '1': 'DeleteAccountRequest',
};

/// Descriptor for `DeleteAccountRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteAccountRequestDescriptor =
    $convert.base64Decode('ChREZWxldGVBY2NvdW50UmVxdWVzdA==');

@$core.Deprecated('Use deleteAccountResponseDescriptor instead')
const DeleteAccountResponse$json = {
  '1': 'DeleteAccountResponse',
};

/// Descriptor for `DeleteAccountResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deleteAccountResponseDescriptor =
    $convert.base64Decode('ChVEZWxldGVBY2NvdW50UmVzcG9uc2U=');

@$core.Deprecated('Use discoverTracksRequestDescriptor instead')
const DiscoverTracksRequest$json = {
  '1': 'DiscoverTracksRequest',
  '2': [
    {'1': 'query', '3': 1, '4': 1, '5': 9, '10': 'query'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

/// Descriptor for `DiscoverTracksRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List discoverTracksRequestDescriptor = $convert.base64Decode(
    'ChVEaXNjb3ZlclRyYWNrc1JlcXVlc3QSFAoFcXVlcnkYASABKAlSBXF1ZXJ5EhQKBWxpbWl0GA'
    'IgASgFUgVsaW1pdA==');

@$core.Deprecated('Use discoverTracksResponseDescriptor instead')
const DiscoverTracksResponse$json = {
  '1': 'DiscoverTracksResponse',
  '2': [
    {
      '1': 'tracks',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.DiscoveredTrack',
      '10': 'tracks'
    },
  ],
};

/// Descriptor for `DiscoverTracksResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List discoverTracksResponseDescriptor =
    $convert.base64Decode(
        'ChZEaXNjb3ZlclRyYWNrc1Jlc3BvbnNlEjMKBnRyYWNrcxgBIAMoCzIbLmRheW1hcmsudjEuRG'
        'lzY292ZXJlZFRyYWNrUgZ0cmFja3M=');

@$core.Deprecated('Use searchPeopleRequestDescriptor instead')
const SearchPeopleRequest$json = {
  '1': 'SearchPeopleRequest',
  '2': [
    {'1': 'query', '3': 1, '4': 1, '5': 9, '10': 'query'},
  ],
};

/// Descriptor for `SearchPeopleRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List searchPeopleRequestDescriptor =
    $convert.base64Decode(
        'ChNTZWFyY2hQZW9wbGVSZXF1ZXN0EhQKBXF1ZXJ5GAEgASgJUgVxdWVyeQ==');

@$core.Deprecated('Use searchPeopleResponseDescriptor instead')
const SearchPeopleResponse$json = {
  '1': 'SearchPeopleResponse',
  '2': [
    {
      '1': 'people',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.daymark.v1.Profile',
      '10': 'people'
    },
  ],
};

/// Descriptor for `SearchPeopleResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List searchPeopleResponseDescriptor = $convert.base64Decode(
    'ChRTZWFyY2hQZW9wbGVSZXNwb25zZRIrCgZwZW9wbGUYASADKAsyEy5kYXltYXJrLnYxLlByb2'
    'ZpbGVSBnBlb3BsZQ==');

@$core.Deprecated('Use createActivityRequestDescriptor instead')
const CreateActivityRequest$json = {
  '1': 'CreateActivityRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'value_type', '3': 2, '4': 1, '5': 9, '10': 'valueType'},
    {'1': 'unit', '3': 3, '4': 1, '5': 9, '10': 'unit'},
    {'1': 'aggregations', '3': 4, '4': 3, '5': 9, '10': 'aggregations'},
    {'1': 'better', '3': 5, '4': 1, '5': 9, '10': 'better'},
  ],
};

/// Descriptor for `CreateActivityRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createActivityRequestDescriptor = $convert.base64Decode(
    'ChVDcmVhdGVBY3Rpdml0eVJlcXVlc3QSEgoEbmFtZRgBIAEoCVIEbmFtZRIdCgp2YWx1ZV90eX'
    'BlGAIgASgJUgl2YWx1ZVR5cGUSEgoEdW5pdBgDIAEoCVIEdW5pdBIiCgxhZ2dyZWdhdGlvbnMY'
    'BCADKAlSDGFnZ3JlZ2F0aW9ucxIWCgZiZXR0ZXIYBSABKAlSBmJldHRlcg==');

@$core.Deprecated('Use createActivityResponseDescriptor instead')
const CreateActivityResponse$json = {
  '1': 'CreateActivityResponse',
  '2': [
    {
      '1': 'activity',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.Activity',
      '10': 'activity'
    },
  ],
};

/// Descriptor for `CreateActivityResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createActivityResponseDescriptor =
    $convert.base64Decode(
        'ChZDcmVhdGVBY3Rpdml0eVJlc3BvbnNlEjAKCGFjdGl2aXR5GAEgASgLMhQuZGF5bWFyay52MS'
        '5BY3Rpdml0eVIIYWN0aXZpdHk=');

@$core.Deprecated('Use getActivityRankingRequestDescriptor instead')
const GetActivityRankingRequest$json = {
  '1': 'GetActivityRankingRequest',
  '2': [
    {'1': 'activity_id', '3': 1, '4': 1, '5': 9, '10': 'activityId'},
    {'1': 'period', '3': 2, '4': 1, '5': 9, '10': 'period'},
    {'1': 'anchor', '3': 3, '4': 1, '5': 9, '10': 'anchor'},
    {'1': 'aggregation', '3': 4, '4': 1, '5': 9, '10': 'aggregation'},
  ],
};

/// Descriptor for `GetActivityRankingRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getActivityRankingRequestDescriptor = $convert.base64Decode(
    'ChlHZXRBY3Rpdml0eVJhbmtpbmdSZXF1ZXN0Eh8KC2FjdGl2aXR5X2lkGAEgASgJUgphY3Rpdm'
    'l0eUlkEhYKBnBlcmlvZBgCIAEoCVIGcGVyaW9kEhYKBmFuY2hvchgDIAEoCVIGYW5jaG9yEiAK'
    'C2FnZ3JlZ2F0aW9uGAQgASgJUgthZ2dyZWdhdGlvbg==');

@$core.Deprecated('Use getActivityRankingResponseDescriptor instead')
const GetActivityRankingResponse$json = {
  '1': 'GetActivityRankingResponse',
  '2': [
    {
      '1': 'period_start',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'periodStart'
    },
    {
      '1': 'period_end',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'periodEnd'
    },
    {'1': 'aggregation', '3': 3, '4': 1, '5': 9, '10': 'aggregation'},
    {'1': 'better', '3': 4, '4': 1, '5': 9, '10': 'better'},
    {
      '1': 'world',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.RankingScope',
      '10': 'world'
    },
    {
      '1': 'country',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.RankingScope',
      '10': 'country'
    },
    {
      '1': 'town',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.daymark.v1.RankingScope',
      '10': 'town'
    },
  ],
};

/// Descriptor for `GetActivityRankingResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getActivityRankingResponseDescriptor = $convert.base64Decode(
    'ChpHZXRBY3Rpdml0eVJhbmtpbmdSZXNwb25zZRI9CgxwZXJpb2Rfc3RhcnQYASABKAsyGi5nb2'
    '9nbGUucHJvdG9idWYuVGltZXN0YW1wUgtwZXJpb2RTdGFydBI5CgpwZXJpb2RfZW5kGAIgASgL'
    'MhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJcGVyaW9kRW5kEiAKC2FnZ3JlZ2F0aW9uGA'
    'MgASgJUgthZ2dyZWdhdGlvbhIWCgZiZXR0ZXIYBCABKAlSBmJldHRlchIuCgV3b3JsZBgFIAEo'
    'CzIYLmRheW1hcmsudjEuUmFua2luZ1Njb3BlUgV3b3JsZBIyCgdjb3VudHJ5GAYgASgLMhguZG'
    'F5bWFyay52MS5SYW5raW5nU2NvcGVSB2NvdW50cnkSLAoEdG93bhgHIAEoCzIYLmRheW1hcmsu'
    'djEuUmFua2luZ1Njb3BlUgR0b3du');

const $core.Map<$core.String, $core.dynamic> DaymarkServiceBase$json = {
  '1': 'DaymarkService',
  '2': [
    {
      '1': 'UpsertProfile',
      '2': '.daymark.v1.UpsertProfileRequest',
      '3': '.daymark.v1.UpsertProfileResponse',
      '4': {}
    },
    {
      '1': 'PushTrack',
      '2': '.daymark.v1.PushTrackRequest',
      '3': '.daymark.v1.PushTrackResponse',
      '4': {}
    },
    {
      '1': 'PushEntry',
      '2': '.daymark.v1.PushEntryRequest',
      '3': '.daymark.v1.PushEntryResponse',
      '4': {}
    },
    {
      '1': 'PushEntryPlace',
      '2': '.daymark.v1.PushEntryPlaceRequest',
      '3': '.daymark.v1.PushEntryPlaceResponse',
      '4': {}
    },
    {
      '1': 'FollowTrack',
      '2': '.daymark.v1.FollowTrackRequest',
      '3': '.daymark.v1.FollowTrackResponse',
      '4': {}
    },
    {
      '1': 'LeaveTrack',
      '2': '.daymark.v1.LeaveTrackRequest',
      '3': '.daymark.v1.LeaveTrackResponse',
      '4': {}
    },
    {
      '1': 'SetNotifications',
      '2': '.daymark.v1.SetNotificationsRequest',
      '3': '.daymark.v1.SetNotificationsResponse',
      '4': {}
    },
    {
      '1': 'AddMember',
      '2': '.daymark.v1.AddMemberRequest',
      '3': '.daymark.v1.AddMemberResponse',
      '4': {}
    },
    {
      '1': 'CreateInvitation',
      '2': '.daymark.v1.CreateInvitationRequest',
      '3': '.daymark.v1.CreateInvitationResponse',
      '4': {}
    },
    {
      '1': 'PreviewInvitation',
      '2': '.daymark.v1.PreviewInvitationRequest',
      '3': '.daymark.v1.PreviewInvitationResponse',
      '4': {}
    },
    {
      '1': 'RedeemInvitation',
      '2': '.daymark.v1.RedeemInvitationRequest',
      '3': '.daymark.v1.RedeemInvitationResponse',
      '4': {}
    },
    {
      '1': 'PullChanges',
      '2': '.daymark.v1.PullChangesRequest',
      '3': '.daymark.v1.PullChangesResponse',
      '4': {}
    },
    {
      '1': 'DiscoverTracks',
      '2': '.daymark.v1.DiscoverTracksRequest',
      '3': '.daymark.v1.DiscoverTracksResponse',
      '4': {}
    },
    {
      '1': 'SearchPeople',
      '2': '.daymark.v1.SearchPeopleRequest',
      '3': '.daymark.v1.SearchPeopleResponse',
      '4': {}
    },
    {
      '1': 'SetBlocked',
      '2': '.daymark.v1.SetBlockedRequest',
      '3': '.daymark.v1.SetBlockedResponse',
      '4': {}
    },
    {
      '1': 'Report',
      '2': '.daymark.v1.ReportRequest',
      '3': '.daymark.v1.ReportResponse',
      '4': {}
    },
    {
      '1': 'DeleteData',
      '2': '.daymark.v1.DeleteDataRequest',
      '3': '.daymark.v1.DeleteDataResponse',
      '4': {}
    },
    {
      '1': 'DeleteAccount',
      '2': '.daymark.v1.DeleteAccountRequest',
      '3': '.daymark.v1.DeleteAccountResponse',
      '4': {}
    },
    {
      '1': 'CreateActivity',
      '2': '.daymark.v1.CreateActivityRequest',
      '3': '.daymark.v1.CreateActivityResponse',
      '4': {}
    },
    {
      '1': 'GetActivityRanking',
      '2': '.daymark.v1.GetActivityRankingRequest',
      '3': '.daymark.v1.GetActivityRankingResponse',
      '4': {}
    },
  ],
};

@$core.Deprecated('Use daymarkServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    DaymarkServiceBase$messageJson = {
  '.daymark.v1.UpsertProfileRequest': UpsertProfileRequest$json,
  '.daymark.v1.Profile': Profile$json,
  '.daymark.v1.UpsertProfileResponse': UpsertProfileResponse$json,
  '.daymark.v1.PushTrackRequest': PushTrackRequest$json,
  '.daymark.v1.Track': Track$json,
  '.google.protobuf.Timestamp': $0.Timestamp$json,
  '.daymark.v1.PushTrackResponse': PushTrackResponse$json,
  '.daymark.v1.PushEntryRequest': PushEntryRequest$json,
  '.daymark.v1.Entry': Entry$json,
  '.daymark.v1.PushEntryResponse': PushEntryResponse$json,
  '.daymark.v1.PushEntryPlaceRequest': PushEntryPlaceRequest$json,
  '.daymark.v1.EntryPlace': EntryPlace$json,
  '.daymark.v1.PushEntryPlaceResponse': PushEntryPlaceResponse$json,
  '.daymark.v1.FollowTrackRequest': FollowTrackRequest$json,
  '.daymark.v1.FollowTrackResponse': FollowTrackResponse$json,
  '.daymark.v1.LeaveTrackRequest': LeaveTrackRequest$json,
  '.daymark.v1.LeaveTrackResponse': LeaveTrackResponse$json,
  '.daymark.v1.SetNotificationsRequest': SetNotificationsRequest$json,
  '.daymark.v1.SetNotificationsResponse': SetNotificationsResponse$json,
  '.daymark.v1.AddMemberRequest': AddMemberRequest$json,
  '.daymark.v1.AddMemberResponse': AddMemberResponse$json,
  '.daymark.v1.CreateInvitationRequest': CreateInvitationRequest$json,
  '.daymark.v1.CreateInvitationResponse': CreateInvitationResponse$json,
  '.daymark.v1.PreviewInvitationRequest': PreviewInvitationRequest$json,
  '.daymark.v1.PreviewInvitationResponse': PreviewInvitationResponse$json,
  '.daymark.v1.RedeemInvitationRequest': RedeemInvitationRequest$json,
  '.daymark.v1.RedeemInvitationResponse': RedeemInvitationResponse$json,
  '.daymark.v1.PullChangesRequest': PullChangesRequest$json,
  '.daymark.v1.PullChangesResponse': PullChangesResponse$json,
  '.daymark.v1.Member': Member$json,
  '.daymark.v1.Activity': Activity$json,
  '.daymark.v1.DiscoverTracksRequest': DiscoverTracksRequest$json,
  '.daymark.v1.DiscoverTracksResponse': DiscoverTracksResponse$json,
  '.daymark.v1.DiscoveredTrack': DiscoveredTrack$json,
  '.daymark.v1.SearchPeopleRequest': SearchPeopleRequest$json,
  '.daymark.v1.SearchPeopleResponse': SearchPeopleResponse$json,
  '.daymark.v1.SetBlockedRequest': SetBlockedRequest$json,
  '.daymark.v1.SetBlockedResponse': SetBlockedResponse$json,
  '.daymark.v1.ReportRequest': ReportRequest$json,
  '.daymark.v1.ReportResponse': ReportResponse$json,
  '.daymark.v1.DeleteDataRequest': DeleteDataRequest$json,
  '.daymark.v1.DeleteDataResponse': DeleteDataResponse$json,
  '.daymark.v1.DeleteAccountRequest': DeleteAccountRequest$json,
  '.daymark.v1.DeleteAccountResponse': DeleteAccountResponse$json,
  '.daymark.v1.CreateActivityRequest': CreateActivityRequest$json,
  '.daymark.v1.CreateActivityResponse': CreateActivityResponse$json,
  '.daymark.v1.GetActivityRankingRequest': GetActivityRankingRequest$json,
  '.daymark.v1.GetActivityRankingResponse': GetActivityRankingResponse$json,
  '.daymark.v1.RankingScope': RankingScope$json,
};

/// Descriptor for `DaymarkService`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List daymarkServiceDescriptor = $convert.base64Decode(
    'Cg5EYXltYXJrU2VydmljZRJWCg1VcHNlcnRQcm9maWxlEiAuZGF5bWFyay52MS5VcHNlcnRQcm'
    '9maWxlUmVxdWVzdBohLmRheW1hcmsudjEuVXBzZXJ0UHJvZmlsZVJlc3BvbnNlIgASSgoJUHVz'
    'aFRyYWNrEhwuZGF5bWFyay52MS5QdXNoVHJhY2tSZXF1ZXN0Gh0uZGF5bWFyay52MS5QdXNoVH'
    'JhY2tSZXNwb25zZSIAEkoKCVB1c2hFbnRyeRIcLmRheW1hcmsudjEuUHVzaEVudHJ5UmVxdWVz'
    'dBodLmRheW1hcmsudjEuUHVzaEVudHJ5UmVzcG9uc2UiABJZCg5QdXNoRW50cnlQbGFjZRIhLm'
    'RheW1hcmsudjEuUHVzaEVudHJ5UGxhY2VSZXF1ZXN0GiIuZGF5bWFyay52MS5QdXNoRW50cnlQ'
    'bGFjZVJlc3BvbnNlIgASUAoLRm9sbG93VHJhY2sSHi5kYXltYXJrLnYxLkZvbGxvd1RyYWNrUm'
    'VxdWVzdBofLmRheW1hcmsudjEuRm9sbG93VHJhY2tSZXNwb25zZSIAEk0KCkxlYXZlVHJhY2sS'
    'HS5kYXltYXJrLnYxLkxlYXZlVHJhY2tSZXF1ZXN0Gh4uZGF5bWFyay52MS5MZWF2ZVRyYWNrUm'
    'VzcG9uc2UiABJfChBTZXROb3RpZmljYXRpb25zEiMuZGF5bWFyay52MS5TZXROb3RpZmljYXRp'
    'b25zUmVxdWVzdBokLmRheW1hcmsudjEuU2V0Tm90aWZpY2F0aW9uc1Jlc3BvbnNlIgASSgoJQW'
    'RkTWVtYmVyEhwuZGF5bWFyay52MS5BZGRNZW1iZXJSZXF1ZXN0Gh0uZGF5bWFyay52MS5BZGRN'
    'ZW1iZXJSZXNwb25zZSIAEl8KEENyZWF0ZUludml0YXRpb24SIy5kYXltYXJrLnYxLkNyZWF0ZU'
    'ludml0YXRpb25SZXF1ZXN0GiQuZGF5bWFyay52MS5DcmVhdGVJbnZpdGF0aW9uUmVzcG9uc2Ui'
    'ABJiChFQcmV2aWV3SW52aXRhdGlvbhIkLmRheW1hcmsudjEuUHJldmlld0ludml0YXRpb25SZX'
    'F1ZXN0GiUuZGF5bWFyay52MS5QcmV2aWV3SW52aXRhdGlvblJlc3BvbnNlIgASXwoQUmVkZWVt'
    'SW52aXRhdGlvbhIjLmRheW1hcmsudjEuUmVkZWVtSW52aXRhdGlvblJlcXVlc3QaJC5kYXltYX'
    'JrLnYxLlJlZGVlbUludml0YXRpb25SZXNwb25zZSIAElAKC1B1bGxDaGFuZ2VzEh4uZGF5bWFy'
    'ay52MS5QdWxsQ2hhbmdlc1JlcXVlc3QaHy5kYXltYXJrLnYxLlB1bGxDaGFuZ2VzUmVzcG9uc2'
    'UiABJZCg5EaXNjb3ZlclRyYWNrcxIhLmRheW1hcmsudjEuRGlzY292ZXJUcmFja3NSZXF1ZXN0'
    'GiIuZGF5bWFyay52MS5EaXNjb3ZlclRyYWNrc1Jlc3BvbnNlIgASUwoMU2VhcmNoUGVvcGxlEh'
    '8uZGF5bWFyay52MS5TZWFyY2hQZW9wbGVSZXF1ZXN0GiAuZGF5bWFyay52MS5TZWFyY2hQZW9w'
    'bGVSZXNwb25zZSIAEk0KClNldEJsb2NrZWQSHS5kYXltYXJrLnYxLlNldEJsb2NrZWRSZXF1ZX'
    'N0Gh4uZGF5bWFyay52MS5TZXRCbG9ja2VkUmVzcG9uc2UiABJBCgZSZXBvcnQSGS5kYXltYXJr'
    'LnYxLlJlcG9ydFJlcXVlc3QaGi5kYXltYXJrLnYxLlJlcG9ydFJlc3BvbnNlIgASTQoKRGVsZX'
    'RlRGF0YRIdLmRheW1hcmsudjEuRGVsZXRlRGF0YVJlcXVlc3QaHi5kYXltYXJrLnYxLkRlbGV0'
    'ZURhdGFSZXNwb25zZSIAElYKDURlbGV0ZUFjY291bnQSIC5kYXltYXJrLnYxLkRlbGV0ZUFjY2'
    '91bnRSZXF1ZXN0GiEuZGF5bWFyay52MS5EZWxldGVBY2NvdW50UmVzcG9uc2UiABJZCg5DcmVh'
    'dGVBY3Rpdml0eRIhLmRheW1hcmsudjEuQ3JlYXRlQWN0aXZpdHlSZXF1ZXN0GiIuZGF5bWFyay'
    '52MS5DcmVhdGVBY3Rpdml0eVJlc3BvbnNlIgASZQoSR2V0QWN0aXZpdHlSYW5raW5nEiUuZGF5'
    'bWFyay52MS5HZXRBY3Rpdml0eVJhbmtpbmdSZXF1ZXN0GiYuZGF5bWFyay52MS5HZXRBY3Rpdm'
    'l0eVJhbmtpbmdSZXNwb25zZSIA');
