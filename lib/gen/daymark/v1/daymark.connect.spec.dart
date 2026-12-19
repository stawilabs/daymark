//
//  Generated code. Do not modify.
//  source: daymark/v1/daymark.proto
//

import "package:connectrpc/connect.dart" as connect;

import "daymark.pb.dart" as daymarkv1daymark;

/// DaymarkService syncs tracks, entries and memberships for the caller.
/// The caller is always the profile in the access token; no request names it.
/// Ids are UUIDs generated on the device, so every write can be retried.
/// Field names match the columns and JSON keys of the SQL functions in
/// apps/default/migrations: rows are converted with protojson, not by hand.
abstract final class DaymarkService {
  /// Fully-qualified name of the DaymarkService service.
  static const name = 'daymark.v1.DaymarkService';

  /// Creates or updates the caller's own profile mirror.
  static const upsertProfile = connect.Spec(
    '/$name/UpsertProfile',
    connect.StreamType.unary,
    daymarkv1daymark.UpsertProfileRequest.new,
    daymarkv1daymark.UpsertProfileResponse.new,
  );

  /// Applies the track if its version is newer; returns the server's row.
  static const pushTrack = connect.Spec(
    '/$name/PushTrack',
    connect.StreamType.unary,
    daymarkv1daymark.PushTrackRequest.new,
    daymarkv1daymark.PushTrackResponse.new,
  );

  /// Applies the entry if its revision is newer; returns the server's row.
  static const pushEntry = connect.Spec(
    '/$name/PushEntry',
    connect.StreamType.unary,
    daymarkv1daymark.PushEntryRequest.new,
    daymarkv1daymark.PushEntryResponse.new,
  );

  /// Stores where one of the caller's entries was recorded. Private.
  static const pushEntryPlace = connect.Spec(
    '/$name/PushEntryPlace',
    connect.StreamType.unary,
    daymarkv1daymark.PushEntryPlaceRequest.new,
    daymarkv1daymark.PushEntryPlaceResponse.new,
  );

  /// Follows a public track.
  static const followTrack = connect.Spec(
    '/$name/FollowTrack',
    connect.StreamType.unary,
    daymarkv1daymark.FollowTrackRequest.new,
    daymarkv1daymark.FollowTrackResponse.new,
  );

  /// Ends the caller's membership of a track.
  static const leaveTrack = connect.Spec(
    '/$name/LeaveTrack',
    connect.StreamType.unary,
    daymarkv1daymark.LeaveTrackRequest.new,
    daymarkv1daymark.LeaveTrackResponse.new,
  );

  static const setNotifications = connect.Spec(
    '/$name/SetNotifications',
    connect.StreamType.unary,
    daymarkv1daymark.SetNotificationsRequest.new,
    daymarkv1daymark.SetNotificationsResponse.new,
  );

  /// Adds a person to a track the caller owns.
  static const addMember = connect.Spec(
    '/$name/AddMember',
    connect.StreamType.unary,
    daymarkv1daymark.AddMemberRequest.new,
    daymarkv1daymark.AddMemberResponse.new,
  );

  static const createInvitation = connect.Spec(
    '/$name/CreateInvitation',
    connect.StreamType.unary,
    daymarkv1daymark.CreateInvitationRequest.new,
    daymarkv1daymark.CreateInvitationResponse.new,
  );

  /// What a share link invites the caller to, before they accept it.
  static const previewInvitation = connect.Spec(
    '/$name/PreviewInvitation',
    connect.StreamType.unary,
    daymarkv1daymark.PreviewInvitationRequest.new,
    daymarkv1daymark.PreviewInvitationResponse.new,
  );

  static const redeemInvitation = connect.Spec(
    '/$name/RedeemInvitation',
    connect.StreamType.unary,
    daymarkv1daymark.RedeemInvitationRequest.new,
    daymarkv1daymark.RedeemInvitationResponse.new,
  );

  /// Everything the caller can see that changed since a previous server_time.
  static const pullChanges = connect.Spec(
    '/$name/PullChanges',
    connect.StreamType.unary,
    daymarkv1daymark.PullChangesRequest.new,
    daymarkv1daymark.PullChangesResponse.new,
  );

  static const discoverTracks = connect.Spec(
    '/$name/DiscoverTracks',
    connect.StreamType.unary,
    daymarkv1daymark.DiscoverTracksRequest.new,
    daymarkv1daymark.DiscoverTracksResponse.new,
  );

  static const searchPeople = connect.Spec(
    '/$name/SearchPeople',
    connect.StreamType.unary,
    daymarkv1daymark.SearchPeopleRequest.new,
    daymarkv1daymark.SearchPeopleResponse.new,
  );

  /// Keeps the caller and a person apart, in both directions, or undoes it.
  static const setBlocked = connect.Spec(
    '/$name/SetBlocked',
    connect.StreamType.unary,
    daymarkv1daymark.SetBlockedRequest.new,
    daymarkv1daymark.SetBlockedResponse.new,
  );

  /// Tells the operators about a track, an entry or a person.
  static const report = connect.Spec(
    '/$name/Report',
    connect.StreamType.unary,
    daymarkv1daymark.ReportRequest.new,
    daymarkv1daymark.ReportResponse.new,
  );

  /// Erases part of the caller's data and keeps the account.
  static const deleteData = connect.Spec(
    '/$name/DeleteData',
    connect.StreamType.unary,
    daymarkv1daymark.DeleteDataRequest.new,
    daymarkv1daymark.DeleteDataResponse.new,
  );

  /// Erases all the caller's data at once, and tells other phones to drop their
  /// copies. The Stawi account is separate and stays.
  static const deleteAccount = connect.Spec(
    '/$name/DeleteAccount',
    connect.StreamType.unary,
    daymarkv1daymark.DeleteAccountRequest.new,
    daymarkv1daymark.DeleteAccountResponse.new,
  );

  /// Creates a community activity, or returns the existing one by name.
  static const createActivity = connect.Spec(
    '/$name/CreateActivity',
    connect.StreamType.unary,
    daymarkv1daymark.CreateActivityRequest.new,
    daymarkv1daymark.CreateActivityResponse.new,
  );

  static const getActivityRanking = connect.Spec(
    '/$name/GetActivityRanking',
    connect.StreamType.unary,
    daymarkv1daymark.GetActivityRankingRequest.new,
    daymarkv1daymark.GetActivityRankingResponse.new,
  );
}
