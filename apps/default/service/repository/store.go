// Package repository runs Daymark's SQL as the calling user.
//
// The rules about who may read or write what live in the database, as row
// level security and the functions in migrations/0001. They only hold for
// the role daymark_client: the service's login role owns the tables and
// bypasses them. Store.as is therefore the only way to the database here.
package repository

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strings"

	"github.com/pitabwire/frame/v3/datastore/pool"
	"google.golang.org/protobuf/encoding/protojson"
	"google.golang.org/protobuf/proto"
	"gorm.io/gorm"

	daymarkv1 "github.com/stawilabs/daymark/gen/go/daymark/v1"
)

const searchPeopleLimit = 20

var errNoCaller = errors.New("no caller")

// Field names in the protos equal the column names, so rows convert both
// ways with protojson. Unset optional fields and timestamps become null.
//
//nolint:gochecknoglobals // immutable codec options
var (
	toRow   = protojson.MarshalOptions{UseProtoNames: true, EmitDefaultValues: true}
	fromRow = protojson.UnmarshalOptions{DiscardUnknown: true}
)

// Store reads and writes Daymark data on behalf of one caller per call.
type Store struct {
	pool pool.Pool
}

// NewStore returns a Store on dbPool.
func NewStore(dbPool pool.Pool) *Store {
	return &Store{pool: dbPool}
}

// as runs fn in a transaction subject to caller's access rules.
func (s *Store) as(ctx context.Context, caller string, fn func(tx *gorm.DB) error) error {
	if caller == "" {
		return errNoCaller
	}
	claims, err := json.Marshal(map[string]string{"sub": caller})
	if err != nil {
		return fmt.Errorf("encode claims: %w", err)
	}
	return s.pool.DB(ctx, false).Transaction(func(tx *gorm.DB) error {
		// Both settings are local: they end with the transaction.
		if txErr := tx.Exec(
			"SELECT set_config('request.jwt.claims', ?, true), set_config('role', 'daymark_client', true)",
			string(claims),
		).Error; txErr != nil {
			return fmt.Errorf("assume caller: %w", txErr)
		}
		return fn(tx)
	})
}

// exec runs a statement that returns nothing.
func (s *Store) exec(ctx context.Context, caller, sql string, args ...any) error {
	return s.as(ctx, caller, func(tx *gorm.DB) error {
		return tx.Exec(sql, args...).Error
	})
}

// query runs sql, which returns one JSON value, and decodes it into out.
func (s *Store) query(ctx context.Context, caller string, out proto.Message, sql string, args ...any) error {
	return s.as(ctx, caller, func(tx *gorm.DB) error {
		var row []byte
		if err := tx.Raw(sql, args...).Row().Scan(&row); err != nil {
			return err
		}
		if len(row) == 0 {
			return errors.New("the database returned no row")
		}
		if err := fromRow.Unmarshal(row, out); err != nil {
			return fmt.Errorf("decode row: %w", err)
		}
		return nil
	})
}

// queryRow is query with a message as the jsonb parameter of sql.
func (s *Store) queryRow(ctx context.Context, caller string, in, out proto.Message, sql string) error {
	row, err := toRow.Marshal(in)
	if err != nil {
		return fmt.Errorf("encode row: %w", err)
	}
	return s.query(ctx, caller, out, sql, string(row))
}

// UpsertProfile writes the caller's own profile. The id is sent as given, so
// a profile that is not the caller's is refused instead of being written
// over theirs.
func (s *Store) UpsertProfile(ctx context.Context, caller string, p *daymarkv1.Profile) error {
	return s.exec(ctx, caller, `
		INSERT INTO profiles AS p (id, username, display_name, avatar_url, in_rankings)
		VALUES (@id, @username, @display_name, @avatar_url, coalesce(CAST(@in_rankings AS boolean), true))
		ON CONFLICT (id) DO UPDATE SET
			username = excluded.username, display_name = excluded.display_name,
			avatar_url = excluded.avatar_url,
			in_rankings = coalesce(CAST(@in_rankings AS boolean), p.in_rankings)`,
		map[string]any{
			"id":           p.GetId(),
			"username":     p.Username,    //nolint:protogetter // unset is stored as null
			"display_name": p.DisplayName, //nolint:protogetter // unset is stored as null
			"avatar_url":   p.AvatarUrl,   //nolint:protogetter // unset is stored as null
			"in_rankings":  p.InRankings,  //nolint:protogetter // unset is stored as null
		})
}

// PushTrack applies the track if newer and returns the stored one.
func (s *Store) PushTrack(ctx context.Context, caller string, t *daymarkv1.Track) (*daymarkv1.Track, error) {
	out := &daymarkv1.Track{}
	return out, s.queryRow(ctx, caller, t, out, "SELECT to_jsonb(r) FROM push_track(?::jsonb) r")
}

// PushEntry applies the entry if newer and returns the stored one.
func (s *Store) PushEntry(ctx context.Context, caller string, e *daymarkv1.Entry) (*daymarkv1.Entry, error) {
	out := &daymarkv1.Entry{}
	return out, s.queryRow(ctx, caller, e, out, "SELECT to_jsonb(r) FROM push_entry(?::jsonb) r")
}

// PushEntryPlace stores where one of the caller's entries was recorded.
func (s *Store) PushEntryPlace(ctx context.Context, caller string, p *daymarkv1.EntryPlace) error {
	return s.queryRow(ctx, caller, p, &daymarkv1.EntryPlace{},
		"SELECT to_jsonb(r) FROM push_entry_place(?::jsonb) r")
}

// FollowTrack follows a public track.
func (s *Store) FollowTrack(ctx context.Context, caller, trackID string) error {
	return s.exec(ctx, caller, "SELECT follow_track(?::uuid)", trackID)
}

// LeaveTrack ends the caller's membership. Leaving twice is fine.
func (s *Store) LeaveTrack(ctx context.Context, caller, trackID string) error {
	return s.exec(ctx, caller, `
		UPDATE track_members SET deleted_at = now()
		WHERE track_id = ?::uuid AND user_id = ? AND deleted_at IS NULL`, trackID, caller)
}

// SetNotifications turns a track's notifications on or off for the caller.
func (s *Store) SetNotifications(ctx context.Context, caller, trackID string, enabled bool) error {
	return s.exec(ctx, caller, `
		UPDATE track_members SET notification_enabled = ?
		WHERE track_id = ?::uuid AND user_id = ?`, enabled, trackID, caller)
}

// AddMember adds a person to a track the caller owns, unless already there.
func (s *Store) AddMember(ctx context.Context, caller string, m *daymarkv1.AddMemberRequest) error {
	return s.exec(ctx, caller, `
		INSERT INTO track_members (track_id, user_id, role) VALUES (?::uuid, ?, ?)
		ON CONFLICT (track_id, user_id) DO NOTHING`, m.GetTrackId(), m.GetUserId(), m.GetRole())
}

// CreateInvitation stores a share link of a track the caller owns.
func (s *Store) CreateInvitation(ctx context.Context, caller string, i *daymarkv1.CreateInvitationRequest) error {
	var expiresAt any
	if i.GetExpiresAt() != nil {
		expiresAt = i.GetExpiresAt().AsTime()
	}
	return s.exec(ctx, caller, `
		INSERT INTO track_invitations (id, track_id, invited_by, invite_code, role, expires_at)
		VALUES (?::uuid, ?::uuid, ?, ?, ?, ?)
		ON CONFLICT (id) DO NOTHING`,
		i.GetId(), i.GetTrackId(), caller, i.GetInviteCode(), i.GetRole(), expiresAt)
}

// PreviewInvitation tells what a share link invites the caller to.
func (s *Store) PreviewInvitation(
	ctx context.Context, caller, code string,
) (*daymarkv1.PreviewInvitationResponse, error) {
	out := &daymarkv1.PreviewInvitationResponse{}
	return out, s.query(ctx, caller, out, "SELECT preview_invitation(?)", code)
}

// RedeemInvitation joins a track through a share link; returns the track id.
func (s *Store) RedeemInvitation(ctx context.Context, caller, code string) (string, error) {
	out := &daymarkv1.Member{}
	err := s.query(ctx, caller, out, "SELECT to_jsonb(r) FROM redeem_invitation(?) r", code)
	return out.GetTrackId(), err
}

// PullChanges returns what changed for the caller since req.since.
func (s *Store) PullChanges(
	ctx context.Context, caller string, req *daymarkv1.PullChangesRequest,
) (*daymarkv1.PullChangesResponse, error) {
	var since any
	if req.GetSince() != nil {
		since = req.GetSince().AsTime()
	}
	out := &daymarkv1.PullChangesResponse{}
	return out, s.query(ctx, caller, out,
		"SELECT pull_changes(?::timestamptz) || jsonb_build_object('blocked', blocked_people())", since)
}

// DiscoverTracks lists public tracks, newest first.
func (s *Store) DiscoverTracks(
	ctx context.Context, caller string, req *daymarkv1.DiscoverTracksRequest,
) (*daymarkv1.DiscoverTracksResponse, error) {
	out := &daymarkv1.DiscoverTracksResponse{}
	return out, s.query(ctx, caller, out, `
		SELECT jsonb_build_object('tracks', coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb))
		FROM discover_tracks(?, ?) r`, req.GetQuery(), req.GetLimit())
}

// SearchPeople finds people whose username or display name contains q.
func (s *Store) SearchPeople(ctx context.Context, caller, q string) (*daymarkv1.SearchPeopleResponse, error) {
	out := &daymarkv1.SearchPeopleResponse{}
	q = strings.TrimPrefix(strings.TrimSpace(q), "@")
	if q == "" {
		return out, nil
	}
	pattern := "%" + strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(q) + "%"
	return out, s.query(ctx, caller, out, `
		SELECT jsonb_build_object('people', coalesce(jsonb_agg(to_jsonb(r)), '[]'::jsonb))
		FROM (
			SELECT id, username, display_name FROM profiles
			WHERE (username ILIKE @pattern OR display_name ILIKE @pattern) AND NOT is_blocked(id)
			ORDER BY username, id LIMIT @limit
		) r`, map[string]any{"pattern": pattern, "limit": searchPeopleLimit})
}

// SetBlocked blocks a person or lifts the block.
func (s *Store) SetBlocked(ctx context.Context, caller, userID string, blocked bool) error {
	return s.exec(ctx, caller, "SELECT set_blocked(?, ?)", userID, blocked)
}

// Report files a report for the operators.
func (s *Store) Report(ctx context.Context, caller string, r *daymarkv1.ReportRequest) error {
	row, err := toRow.Marshal(r)
	if err != nil {
		return fmt.Errorf("encode report: %w", err)
	}
	return s.exec(ctx, caller, "SELECT report_content(?::jsonb)", string(row))
}

// DeleteData erases the part of the caller's data that r describes.
func (s *Store) DeleteData(
	ctx context.Context, caller string, r *daymarkv1.DeleteDataRequest,
) (*daymarkv1.DeleteDataResponse, error) {
	out := &daymarkv1.DeleteDataResponse{}
	return out, s.queryRow(ctx, caller, r, out, "SELECT jsonb_build_object('entries', delete_my_data(?::jsonb))")
}

// DeleteAccount erases everything the caller has in Daymark.
func (s *Store) DeleteAccount(ctx context.Context, caller string) error {
	return s.exec(ctx, caller, "SELECT delete_my_account()")
}

// CreateActivity creates a community activity or returns the existing one.
func (s *Store) CreateActivity(
	ctx context.Context, caller string, req *daymarkv1.CreateActivityRequest,
) (*daymarkv1.Activity, error) {
	out := &daymarkv1.Activity{}
	return out, s.queryRow(ctx, caller, req, out, `
		SELECT to_jsonb(r) FROM (SELECT ?::jsonb AS p) req, create_activity(
			p->>'name', p->>'value_type', p->>'unit',
			ARRAY(SELECT jsonb_array_elements_text(p->'aggregations')),
			nullif(p->>'better', '')) r`)
}

// ActivityRanking compares the caller with everyone taking part.
func (s *Store) ActivityRanking(
	ctx context.Context, caller string, req *daymarkv1.GetActivityRankingRequest,
) (*daymarkv1.GetActivityRankingResponse, error) {
	out := &daymarkv1.GetActivityRankingResponse{}
	return out, s.query(ctx, caller, out, "SELECT activity_ranking(?::uuid, ?, ?::text::date, ?)",
		req.GetActivityId(), req.GetPeriod(), req.GetAnchor(), req.GetAggregation())
}
