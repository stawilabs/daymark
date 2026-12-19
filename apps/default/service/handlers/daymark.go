// Package handlers serves the Daymark API.
package handlers

import (
	"context"

	"connectrpc.com/connect/v2"
	"github.com/pitabwire/frame/v3/security"

	"github.com/stawilabs/daymark/apps/default/service/repository"
	daymarkv1 "github.com/stawilabs/daymark/gen/go/daymark/v1"
	"github.com/stawilabs/daymark/gen/go/daymark/v1/daymarkv1connect"
)

// Daymark implements DaymarkService. It identifies the caller and maps
// errors; the rules themselves are in the database (see repository).
type Daymark struct {
	daymarkv1connect.UnimplementedDaymarkServiceHandler

	store *repository.Store
}

// NewDaymark returns the service backed by store.
func NewDaymark(store *repository.Store) *Daymark {
	return &Daymark{store: store}
}

// call runs fn for the authenticated caller and maps its error.
func call[T any](ctx context.Context, fn func(caller string) (T, error)) (T, error) {
	var zero T
	caller := security.ClaimsFromContext(ctx).GetProfileID()
	if caller == "" {
		return zero, connect.NewError(connect.CodeUnauthenticated, "sign in required")
	}
	out, err := fn(caller)
	if err != nil {
		return zero, toAPI(ctx, err)
	}
	return out, nil
}

func (d *Daymark) UpsertProfile(
	ctx context.Context, req *daymarkv1.UpsertProfileRequest,
) (*daymarkv1.UpsertProfileResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.UpsertProfileResponse, error) {
		return &daymarkv1.UpsertProfileResponse{}, d.store.UpsertProfile(ctx, caller, req.GetProfile())
	})
}

func (d *Daymark) PushTrack(
	ctx context.Context, req *daymarkv1.PushTrackRequest,
) (*daymarkv1.PushTrackResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.PushTrackResponse, error) {
		track, err := d.store.PushTrack(ctx, caller, req.GetTrack())
		return &daymarkv1.PushTrackResponse{Track: track}, err
	})
}

func (d *Daymark) PushEntry(
	ctx context.Context, req *daymarkv1.PushEntryRequest,
) (*daymarkv1.PushEntryResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.PushEntryResponse, error) {
		entry, err := d.store.PushEntry(ctx, caller, req.GetEntry())
		return &daymarkv1.PushEntryResponse{Entry: entry}, err
	})
}

func (d *Daymark) PushEntryPlace(
	ctx context.Context, req *daymarkv1.PushEntryPlaceRequest,
) (*daymarkv1.PushEntryPlaceResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.PushEntryPlaceResponse, error) {
		return &daymarkv1.PushEntryPlaceResponse{}, d.store.PushEntryPlace(ctx, caller, req.GetPlace())
	})
}

func (d *Daymark) FollowTrack(
	ctx context.Context, req *daymarkv1.FollowTrackRequest,
) (*daymarkv1.FollowTrackResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.FollowTrackResponse, error) {
		return &daymarkv1.FollowTrackResponse{}, d.store.FollowTrack(ctx, caller, req.GetTrackId())
	})
}

func (d *Daymark) LeaveTrack(
	ctx context.Context, req *daymarkv1.LeaveTrackRequest,
) (*daymarkv1.LeaveTrackResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.LeaveTrackResponse, error) {
		return &daymarkv1.LeaveTrackResponse{}, d.store.LeaveTrack(ctx, caller, req.GetTrackId())
	})
}

func (d *Daymark) SetNotifications(
	ctx context.Context, req *daymarkv1.SetNotificationsRequest,
) (*daymarkv1.SetNotificationsResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.SetNotificationsResponse, error) {
		return &daymarkv1.SetNotificationsResponse{},
			d.store.SetNotifications(ctx, caller, req.GetTrackId(), req.GetEnabled())
	})
}

func (d *Daymark) AddMember(
	ctx context.Context, req *daymarkv1.AddMemberRequest,
) (*daymarkv1.AddMemberResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.AddMemberResponse, error) {
		return &daymarkv1.AddMemberResponse{}, d.store.AddMember(ctx, caller, req)
	})
}

func (d *Daymark) CreateInvitation(
	ctx context.Context, req *daymarkv1.CreateInvitationRequest,
) (*daymarkv1.CreateInvitationResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.CreateInvitationResponse, error) {
		return &daymarkv1.CreateInvitationResponse{}, d.store.CreateInvitation(ctx, caller, req)
	})
}

func (d *Daymark) PreviewInvitation(
	ctx context.Context, req *daymarkv1.PreviewInvitationRequest,
) (*daymarkv1.PreviewInvitationResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.PreviewInvitationResponse, error) {
		return d.store.PreviewInvitation(ctx, caller, req.GetInviteCode())
	})
}

func (d *Daymark) RedeemInvitation(
	ctx context.Context, req *daymarkv1.RedeemInvitationRequest,
) (*daymarkv1.RedeemInvitationResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.RedeemInvitationResponse, error) {
		trackID, err := d.store.RedeemInvitation(ctx, caller, req.GetInviteCode())
		return &daymarkv1.RedeemInvitationResponse{TrackId: trackID}, err
	})
}

func (d *Daymark) PullChanges(
	ctx context.Context, req *daymarkv1.PullChangesRequest,
) (*daymarkv1.PullChangesResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.PullChangesResponse, error) {
		return d.store.PullChanges(ctx, caller, req)
	})
}

func (d *Daymark) DiscoverTracks(
	ctx context.Context, req *daymarkv1.DiscoverTracksRequest,
) (*daymarkv1.DiscoverTracksResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.DiscoverTracksResponse, error) {
		return d.store.DiscoverTracks(ctx, caller, req)
	})
}

func (d *Daymark) SearchPeople(
	ctx context.Context, req *daymarkv1.SearchPeopleRequest,
) (*daymarkv1.SearchPeopleResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.SearchPeopleResponse, error) {
		return d.store.SearchPeople(ctx, caller, req.GetQuery())
	})
}

func (d *Daymark) SetBlocked(
	ctx context.Context, req *daymarkv1.SetBlockedRequest,
) (*daymarkv1.SetBlockedResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.SetBlockedResponse, error) {
		return &daymarkv1.SetBlockedResponse{}, d.store.SetBlocked(ctx, caller, req.GetUserId(), req.GetBlocked())
	})
}

func (d *Daymark) Report(
	ctx context.Context, req *daymarkv1.ReportRequest,
) (*daymarkv1.ReportResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.ReportResponse, error) {
		return &daymarkv1.ReportResponse{}, d.store.Report(ctx, caller, req)
	})
}

func (d *Daymark) DeleteData(
	ctx context.Context, req *daymarkv1.DeleteDataRequest,
) (*daymarkv1.DeleteDataResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.DeleteDataResponse, error) {
		return d.store.DeleteData(ctx, caller, req)
	})
}

func (d *Daymark) DeleteAccount(
	ctx context.Context, _ *daymarkv1.DeleteAccountRequest,
) (*daymarkv1.DeleteAccountResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.DeleteAccountResponse, error) {
		return &daymarkv1.DeleteAccountResponse{}, d.store.DeleteAccount(ctx, caller)
	})
}

func (d *Daymark) CreateActivity(
	ctx context.Context, req *daymarkv1.CreateActivityRequest,
) (*daymarkv1.CreateActivityResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.CreateActivityResponse, error) {
		activity, err := d.store.CreateActivity(ctx, caller, req)
		return &daymarkv1.CreateActivityResponse{Activity: activity}, err
	})
}

func (d *Daymark) GetActivityRanking(
	ctx context.Context, req *daymarkv1.GetActivityRankingRequest,
) (*daymarkv1.GetActivityRankingResponse, error) {
	return call(ctx, func(caller string) (*daymarkv1.GetActivityRankingResponse, error) {
		return d.store.ActivityRanking(ctx, caller, req)
	})
}
