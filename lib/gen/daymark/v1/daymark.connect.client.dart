//
//  Generated code. Do not modify.
//  source: daymark/v1/daymark.proto
//

import "package:connectrpc/connect.dart" as connect;

import "daymark.pb.dart" as daymarkv1daymark;
import "daymark.connect.spec.dart" as specs;

/// DaymarkService syncs tracks, entries and memberships for the caller.
/// The caller is always the profile in the access token; no request names it.
/// Ids are UUIDs generated on the device, so every write can be retried.
/// Field names match the columns and JSON keys of the SQL functions in
/// apps/default/migrations: rows are converted with protojson, not by hand.
extension type DaymarkServiceClient(connect.Transport _transport) {
  /// Creates or updates the caller's own profile mirror.
  Future<daymarkv1daymark.UpsertProfileResponse> upsertProfile(
    daymarkv1daymark.UpsertProfileRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.upsertProfile,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Applies the track if its version is newer; returns the server's row.
  Future<daymarkv1daymark.PushTrackResponse> pushTrack(
    daymarkv1daymark.PushTrackRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.pushTrack,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Applies the entry if its revision is newer; returns the server's row.
  Future<daymarkv1daymark.PushEntryResponse> pushEntry(
    daymarkv1daymark.PushEntryRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.pushEntry,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Stores where one of the caller's entries was recorded. Private.
  Future<daymarkv1daymark.PushEntryPlaceResponse> pushEntryPlace(
    daymarkv1daymark.PushEntryPlaceRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.pushEntryPlace,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Follows a public track.
  Future<daymarkv1daymark.FollowTrackResponse> followTrack(
    daymarkv1daymark.FollowTrackRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.followTrack,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Ends the caller's membership of a track.
  Future<daymarkv1daymark.LeaveTrackResponse> leaveTrack(
    daymarkv1daymark.LeaveTrackRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.leaveTrack,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<daymarkv1daymark.SetNotificationsResponse> setNotifications(
    daymarkv1daymark.SetNotificationsRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.setNotifications,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Adds a person to a track the caller owns.
  Future<daymarkv1daymark.AddMemberResponse> addMember(
    daymarkv1daymark.AddMemberRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.addMember,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<daymarkv1daymark.CreateInvitationResponse> createInvitation(
    daymarkv1daymark.CreateInvitationRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.createInvitation,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// What a share link invites the caller to, before they accept it.
  Future<daymarkv1daymark.PreviewInvitationResponse> previewInvitation(
    daymarkv1daymark.PreviewInvitationRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.previewInvitation,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<daymarkv1daymark.RedeemInvitationResponse> redeemInvitation(
    daymarkv1daymark.RedeemInvitationRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.redeemInvitation,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Everything the caller can see that changed since a previous server_time.
  Future<daymarkv1daymark.PullChangesResponse> pullChanges(
    daymarkv1daymark.PullChangesRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.pullChanges,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<daymarkv1daymark.DiscoverTracksResponse> discoverTracks(
    daymarkv1daymark.DiscoverTracksRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.discoverTracks,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<daymarkv1daymark.SearchPeopleResponse> searchPeople(
    daymarkv1daymark.SearchPeopleRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.searchPeople,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Keeps the caller and a person apart, in both directions, or undoes it.
  Future<daymarkv1daymark.SetBlockedResponse> setBlocked(
    daymarkv1daymark.SetBlockedRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.setBlocked,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Tells the operators about a track, an entry or a person.
  Future<daymarkv1daymark.ReportResponse> report(
    daymarkv1daymark.ReportRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.report,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Erases part of the caller's data and keeps the account.
  Future<daymarkv1daymark.DeleteDataResponse> deleteData(
    daymarkv1daymark.DeleteDataRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.deleteData,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Erases all the caller's data at once, and tells other phones to drop their
  /// copies. The Stawi account is separate and stays.
  Future<daymarkv1daymark.DeleteAccountResponse> deleteAccount(
    daymarkv1daymark.DeleteAccountRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.deleteAccount,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  /// Creates a community activity, or returns the existing one by name.
  Future<daymarkv1daymark.CreateActivityResponse> createActivity(
    daymarkv1daymark.CreateActivityRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.createActivity,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }

  Future<daymarkv1daymark.GetActivityRankingResponse> getActivityRanking(
    daymarkv1daymark.GetActivityRankingRequest input, {
    connect.Headers? headers,
    connect.AbortSignal? signal,
    Function(connect.Headers)? onHeader,
    Function(connect.Headers)? onTrailer,
  }) {
    return connect.Client(_transport).unary(
      specs.DaymarkService.getActivityRanking,
      input,
      signal: signal,
      headers: headers,
      onHeader: onHeader,
      onTrailer: onTrailer,
    );
  }
}
