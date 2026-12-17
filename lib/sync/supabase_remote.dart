import 'dart:async';
import 'dart:io';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import '../domain/track_types.dart';
import 'remote_api.dart';

/// [RemoteApi] over Supabase PostgREST RPCs and Realtime.
class SupabaseRemote implements RemoteApi {
  SupabaseRemote(this.client, {this.onUnauthorized});

  final SupabaseClient client;

  /// Called when the server rejects the token, so a fresh one is exchanged.
  final void Function()? onUnauthorized;

  /// Postgres errors that will fail identically on every retry.
  static const _permanentCodes = {
    '42501', // insufficient_privilege / RLS
    '23505', // unique_violation
    '23514', // check_violation
    '22023', // invalid_parameter_value
    '22P02', // invalid_text_representation
    '22007', // invalid_datetime_format
  };

  /// Token expired or not accepted: fetch a new one and retry later.
  static const _authCodes = {'PGRST301', 'PGRST302', 'PGRST303', '401'};

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 30));
    } on PostgrestException catch (e) {
      if (_authCodes.contains(e.code)) {
        onUnauthorized?.call();
        throw RemoteException(e.message);
      }
      // 23503 (missing parent) and P0002 (entry not on the server yet) are
      // retried: the parent may still be on its way.
      throw RemoteException(
        e.message,
        permanent: _permanentCodes.contains(e.code),
        code: e.code,
      );
    } on AuthError catch (e) {
      final offline = {
        AuthErrorCode.offline,
        AuthErrorCode.networkError,
        AuthErrorCode.networkTimeout,
      }.contains(e.code);
      throw RemoteException(e.message, offline: offline);
    } on SocketException catch (e) {
      throw RemoteException(e.message, offline: true);
    } on http.ClientException catch (e) {
      throw RemoteException(e.message, offline: true);
    } on TimeoutException {
      throw const RemoteException(
        'The server took too long to answer',
        offline: true,
      );
    }
  }

  Future<Map<String, dynamic>> _rpcRow(
    String fn,
    Map<String, dynamic> params,
  ) => _guard(() async {
    final res = await client.rpc<dynamic>(fn, params: params);
    return Map<String, dynamic>.from(res as Map);
  });

  @override
  Future<void> upsertProfile(Map<String, Object?> profile) =>
      _guard(() => client.from('profiles').upsert(profile));

  @override
  Future<Map<String, dynamic>> pushTrack(Map<String, Object?> track) =>
      _rpcRow('push_track', {'p': track});

  @override
  Future<Map<String, dynamic>> pushEntry(Map<String, Object?> entry) =>
      _rpcRow('push_entry', {'p': entry});

  @override
  Future<Map<String, dynamic>> createActivity(Map<String, Object?> a) =>
      _rpcRow('create_activity', {
        'p_name': a['name'],
        'p_value_type': a['value_type'],
        'p_unit': a['unit'],
        'p_aggregations': a['aggregations'],
        'p_better': a['better'],
      });

  @override
  Future<void> pushEntryPlace(Map<String, Object?> p) =>
      _guard(() => client.rpc<dynamic>('push_entry_place', params: {'p': p}));

  @override
  Future<Map<String, dynamic>> activityRanking({
    required String activityId,
    required String period,
    required DateTime anchor,
    required Aggregation aggregation,
  }) => _rpcRow('activity_ranking', {
    'p_activity': activityId,
    'p_period': period,
    'p_anchor': anchor.toIso8601String().substring(0, 10),
    'p_aggregation': aggregation.code,
  });

  @override
  Future<void> follow(String trackId) => _guard(
    () => client.rpc<dynamic>('follow_track', params: {'p_track': trackId}),
  );

  @override
  Future<void> leave(String trackId, String userId) => _guard(
    () => client
        .from('track_members')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('track_id', trackId)
        .eq('user_id', userId),
  );

  @override
  Future<void> setNotifications(String trackId, String userId, bool enabled) =>
      _guard(
        () => client
            .from('track_members')
            .update({'notification_enabled': enabled})
            .eq('track_id', trackId)
            .eq('user_id', userId),
      );

  @override
  Future<void> createInvitation(Map<String, Object?> invitation) => _guard(
    () => client
        .from('track_invitations')
        .upsert(invitation, ignoreDuplicates: true),
  );

  @override
  Future<void> addMember(Map<String, Object?> member) => _guard(
    () => client
        .from('track_members')
        .upsert(member, onConflict: 'track_id,user_id', ignoreDuplicates: true),
  );

  @override
  Future<PullResult> pull(DateTime? since) => _guard(() async {
    final res = await client.rpc<dynamic>(
      'pull_changes',
      params: {'p_since': since?.toUtc().toIso8601String()},
    );
    return PullResult.fromJson(Map<String, dynamic>.from(res as Map));
  });

  @override
  Future<String> redeemInvitation(String code) async {
    try {
      final row = await _rpcRow('redeem_invitation', {'p_code': code});
      return row['track_id'] as String;
    } on RemoteException catch (e) {
      // P0002 is transient for the outbox, but a bad code never becomes valid.
      if (e.code == 'P0002') {
        throw RemoteException(e.message, permanent: true);
      }
      rethrow;
    }
  }

  @override
  Future<List<DiscoveredTrack>> discover(String? query) => _guard(() async {
    final res = await client.rpc<dynamic>(
      'discover_tracks',
      params: {'p_query': query, 'p_limit': 40},
    );
    return [
      for (final r in res as List)
        DiscoveredTrack.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
  });

  @override
  Future<List<PersonResult>> searchPeople(String query) => _guard(() async {
    final q = query.trim().replaceAll(RegExp(r'^@'), '');
    if (q.isEmpty) return const <PersonResult>[];
    final pattern = '%${q.replaceAll(RegExp(r'[%_,()]'), '')}%';
    final rows = await client
        .from('profiles')
        .select('id, username, display_name')
        .or('username.ilike.$pattern,display_name.ilike.$pattern')
        .limit(20);
    return [
      for (final r in rows)
        PersonResult(
          r['id'] as String,
          r['username'] as String?,
          r['display_name'] as String?,
        ),
    ];
  });

  /// Realtime is a hint to pull, not a data source: RLS-filtered change
  /// events trigger a pull, which stays the single reconciliation path.
  @override
  Stream<void> changes() {
    late final StreamController<void> controller;
    RealtimeChannel? channel;
    controller = StreamController<void>.broadcast(
      onListen: () {
        channel = client.channel('daymark-changes');
        for (final table in ['entries', 'tracks', 'track_members']) {
          channel!.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: (_) => controller.add(null),
          );
        }
        channel!.subscribe();
      },
      onCancel: () async {
        final c = channel;
        channel = null;
        if (c != null) await client.removeChannel(c);
      },
    );
    return controller.stream;
  }
}
