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

import 'daymark.pb.dart' as $1;
import 'daymark.pbjson.dart';

export 'daymark.pb.dart';

abstract class DaymarkServiceBase extends $pb.GeneratedService {
  $async.Future<$1.UpsertProfileResponse> upsertProfile(
      $pb.ServerContext ctx, $1.UpsertProfileRequest request);
  $async.Future<$1.PushTrackResponse> pushTrack(
      $pb.ServerContext ctx, $1.PushTrackRequest request);
  $async.Future<$1.PushEntryResponse> pushEntry(
      $pb.ServerContext ctx, $1.PushEntryRequest request);
  $async.Future<$1.PushEntryPlaceResponse> pushEntryPlace(
      $pb.ServerContext ctx, $1.PushEntryPlaceRequest request);
  $async.Future<$1.FollowTrackResponse> followTrack(
      $pb.ServerContext ctx, $1.FollowTrackRequest request);
  $async.Future<$1.LeaveTrackResponse> leaveTrack(
      $pb.ServerContext ctx, $1.LeaveTrackRequest request);
  $async.Future<$1.SetNotificationsResponse> setNotifications(
      $pb.ServerContext ctx, $1.SetNotificationsRequest request);
  $async.Future<$1.AddMemberResponse> addMember(
      $pb.ServerContext ctx, $1.AddMemberRequest request);
  $async.Future<$1.CreateInvitationResponse> createInvitation(
      $pb.ServerContext ctx, $1.CreateInvitationRequest request);
  $async.Future<$1.PreviewInvitationResponse> previewInvitation(
      $pb.ServerContext ctx, $1.PreviewInvitationRequest request);
  $async.Future<$1.RedeemInvitationResponse> redeemInvitation(
      $pb.ServerContext ctx, $1.RedeemInvitationRequest request);
  $async.Future<$1.PullChangesResponse> pullChanges(
      $pb.ServerContext ctx, $1.PullChangesRequest request);
  $async.Future<$1.DiscoverTracksResponse> discoverTracks(
      $pb.ServerContext ctx, $1.DiscoverTracksRequest request);
  $async.Future<$1.SearchPeopleResponse> searchPeople(
      $pb.ServerContext ctx, $1.SearchPeopleRequest request);
  $async.Future<$1.SetBlockedResponse> setBlocked(
      $pb.ServerContext ctx, $1.SetBlockedRequest request);
  $async.Future<$1.ReportResponse> report(
      $pb.ServerContext ctx, $1.ReportRequest request);
  $async.Future<$1.DeleteDataResponse> deleteData(
      $pb.ServerContext ctx, $1.DeleteDataRequest request);
  $async.Future<$1.DeleteAccountResponse> deleteAccount(
      $pb.ServerContext ctx, $1.DeleteAccountRequest request);
  $async.Future<$1.CreateActivityResponse> createActivity(
      $pb.ServerContext ctx, $1.CreateActivityRequest request);
  $async.Future<$1.GetActivityRankingResponse> getActivityRanking(
      $pb.ServerContext ctx, $1.GetActivityRankingRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'UpsertProfile':
        return $1.UpsertProfileRequest();
      case 'PushTrack':
        return $1.PushTrackRequest();
      case 'PushEntry':
        return $1.PushEntryRequest();
      case 'PushEntryPlace':
        return $1.PushEntryPlaceRequest();
      case 'FollowTrack':
        return $1.FollowTrackRequest();
      case 'LeaveTrack':
        return $1.LeaveTrackRequest();
      case 'SetNotifications':
        return $1.SetNotificationsRequest();
      case 'AddMember':
        return $1.AddMemberRequest();
      case 'CreateInvitation':
        return $1.CreateInvitationRequest();
      case 'PreviewInvitation':
        return $1.PreviewInvitationRequest();
      case 'RedeemInvitation':
        return $1.RedeemInvitationRequest();
      case 'PullChanges':
        return $1.PullChangesRequest();
      case 'DiscoverTracks':
        return $1.DiscoverTracksRequest();
      case 'SearchPeople':
        return $1.SearchPeopleRequest();
      case 'SetBlocked':
        return $1.SetBlockedRequest();
      case 'Report':
        return $1.ReportRequest();
      case 'DeleteData':
        return $1.DeleteDataRequest();
      case 'DeleteAccount':
        return $1.DeleteAccountRequest();
      case 'CreateActivity':
        return $1.CreateActivityRequest();
      case 'GetActivityRanking':
        return $1.GetActivityRankingRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'UpsertProfile':
        return upsertProfile(ctx, request as $1.UpsertProfileRequest);
      case 'PushTrack':
        return pushTrack(ctx, request as $1.PushTrackRequest);
      case 'PushEntry':
        return pushEntry(ctx, request as $1.PushEntryRequest);
      case 'PushEntryPlace':
        return pushEntryPlace(ctx, request as $1.PushEntryPlaceRequest);
      case 'FollowTrack':
        return followTrack(ctx, request as $1.FollowTrackRequest);
      case 'LeaveTrack':
        return leaveTrack(ctx, request as $1.LeaveTrackRequest);
      case 'SetNotifications':
        return setNotifications(ctx, request as $1.SetNotificationsRequest);
      case 'AddMember':
        return addMember(ctx, request as $1.AddMemberRequest);
      case 'CreateInvitation':
        return createInvitation(ctx, request as $1.CreateInvitationRequest);
      case 'PreviewInvitation':
        return previewInvitation(ctx, request as $1.PreviewInvitationRequest);
      case 'RedeemInvitation':
        return redeemInvitation(ctx, request as $1.RedeemInvitationRequest);
      case 'PullChanges':
        return pullChanges(ctx, request as $1.PullChangesRequest);
      case 'DiscoverTracks':
        return discoverTracks(ctx, request as $1.DiscoverTracksRequest);
      case 'SearchPeople':
        return searchPeople(ctx, request as $1.SearchPeopleRequest);
      case 'SetBlocked':
        return setBlocked(ctx, request as $1.SetBlockedRequest);
      case 'Report':
        return report(ctx, request as $1.ReportRequest);
      case 'DeleteData':
        return deleteData(ctx, request as $1.DeleteDataRequest);
      case 'DeleteAccount':
        return deleteAccount(ctx, request as $1.DeleteAccountRequest);
      case 'CreateActivity':
        return createActivity(ctx, request as $1.CreateActivityRequest);
      case 'GetActivityRanking':
        return getActivityRanking(ctx, request as $1.GetActivityRankingRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => DaymarkServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => DaymarkServiceBase$messageJson;
}
