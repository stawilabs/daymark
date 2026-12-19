package handlers_test

import (
	"bytes"
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"net/url"
	"testing"
	"time"

	"connectrpc.com/connect/v2"
	"connectrpc.com/connect/v2/connecthttp"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/pitabwire/frame/v3"
	"github.com/pitabwire/frame/v3/datastore"
	"github.com/pitabwire/frame/v3/frametests"
	"github.com/pitabwire/frame/v3/frametests/definition"
	"github.com/pitabwire/frame/v3/frametests/deps/testpostgres"
	"github.com/pitabwire/frame/v3/security"
	"github.com/pitabwire/util"
	"github.com/stretchr/testify/require"
	"github.com/stretchr/testify/suite"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/timestamppb"

	appconfig "github.com/stawilabs/daymark/apps/default/config"
	"github.com/stawilabs/daymark/apps/default/service/handlers"
	"github.com/stawilabs/daymark/apps/default/service/repository"
	daymarkv1 "github.com/stawilabs/daymark/gen/go/daymark/v1"
	"github.com/stawilabs/daymark/gen/go/daymark/v1/daymarkv1connect"
)

const migrationsDir = "../../migrations/0001"

// tokenIsProfile stands in for the identity provider: the bearer token is
// the profile id. Everything behind it is real.
type tokenIsProfile struct{}

func (tokenIsProfile) Authenticate(
	ctx context.Context, token string, _ ...security.AuthOption,
) (context.Context, error) {
	if token == "expired" {
		return nil, errors.New("token is expired")
	}
	claims := &security.AuthenticationClaims{ProfileID: token, TenantID: "t1", PartitionID: "p1"}
	if token == "anonymous" {
		claims.ProfileID = ""
	}
	return claims.ClaimsToContext(ctx), nil
}

type env struct {
	t   *testing.T
	url string
}

// as returns a client signed in as profile ("" sends no token).
func (e *env) as(profile string) daymarkv1connect.DaymarkServiceClient {
	return daymarkv1connect.NewDaymarkServiceClient(connect.NewClient(
		connecthttp.NewTransport(&tokenClient{token: profile}, e.url)))
}

// tokenClient is an HTTP client that sends token.
type tokenClient struct{ token string }

func (c *tokenClient) Do(req *http.Request) (*http.Response, error) {
	if c.token != "" {
		req.Header.Set("Authorization", "Bearer "+c.token)
	}
	return http.DefaultClient.Do(req)
}

type Suite struct {
	frametests.FrameBaseTestSuite
}

func TestDaymark(t *testing.T) {
	suite.Run(t, new(Suite))
}

func (s *Suite) SetupSuite() {
	s.InitResourceFunc = func(context.Context) []definition.TestResource {
		return []definition.TestResource{
			testpostgres.NewWithOpts("daymark_test", definition.WithImageName("postgres:18-alpine")),
		}
	}
	s.FrameBaseTestSuite.SetupSuite()
}

// clusterDatabase creates an empty database laid out as in the cluster: an
// ordinary role owns it, and pg_stat_statements was installed by a superuser.
func clusterDatabase(ctx context.Context, t *testing.T, superuserDSN string) string {
	t.Helper()
	db := "daymark_" + util.RandomAlphaNumericString(8)
	exec := func(dsn string, statements ...string) {
		conn, err := pgx.Connect(ctx, dsn)
		require.NoError(t, err)
		defer func() { _ = conn.Close(ctx) }()
		for _, sql := range statements {
			_, err = conn.Exec(ctx, sql)
			require.NoError(t, err, sql)
		}
	}
	exec(superuserDSN,
		`DO $$ BEGIN
			IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'daymark_client') THEN
				CREATE ROLE daymark_client NOLOGIN;
				CREATE ROLE daymark LOGIN PASSWORD 'daymark' IN ROLE daymark_client;
			END IF;
		END $$`,
		"CREATE DATABASE "+pgx.Identifier{db}.Sanitize()+" OWNER daymark",
	)
	dsn, err := url.Parse(superuserDSN)
	require.NoError(t, err)
	dsn.Path = "/" + db
	exec(dsn.String(), "CREATE EXTENSION pg_stat_statements")
	dsn.User = url.UserPassword("daymark", "daymark")
	return dsn.String()
}

// run gives each test its own migrated database and HTTP server.
func (s *Suite) run(fn func(t *testing.T, e *env)) {
	deps := []*definition.DependencyOption{
		definition.NewDependancyOption("pg", util.RandomAlphaNumericString(6), s.Resources()),
	}
	frametests.WithTestDependencies(s.T(), deps, func(t *testing.T, dep *definition.DependencyOption) {
		t.Setenv("OTEL_TRACES_EXPORTER", "none")
		ctx := t.Context()

		var cfg appconfig.Config
		cfg.RunServiceSecurely = false
		cfg.DatabasePrimaryURL = []string{
			clusterDatabase(ctx, t, dep.ByIsDatabase(ctx).GetDS(ctx).String()),
		}
		ctx, svc := frame.NewServiceWithContext(ctx, frame.WithName("daymark-test"), frame.WithConfig(&cfg),
			frametests.WithNoopDriver(), frame.WithDatastore())
		t.Cleanup(func() { svc.Stop(context.Background()) })

		dm := svc.DatastoreManager()
		require.NoError(t, repository.Migrate(ctx, dm, migrationsDir))
		require.NoError(t, repository.Migrate(ctx, dm, migrationsDir), "migrating again changes nothing")

		store := repository.NewStore(dm.GetPool(ctx, datastore.DefaultPoolName))
		server, err := handlers.NewServer(ctx, store, tokenIsProfile{})
		require.NoError(t, err)
		srv := httptest.NewServer(server)
		t.Cleanup(srv.Close)
		fn(t, &env{t: t, url: srv.URL})
	})
}

func (e *env) signUp(profiles ...string) {
	e.t.Helper()
	for _, id := range profiles {
		_, err := e.as(id).UpsertProfile(e.t.Context(), &daymarkv1.UpsertProfileRequest{
			Profile: &daymarkv1.Profile{Id: id, Username: &id, DisplayName: proto.String(id + " name")},
		})
		require.NoError(e.t, err)
	}
}

func newTrack(visibility string) *daymarkv1.Track {
	now := timestamppb.Now()
	return &daymarkv1.Track{
		Id: uuid.NewString(), Name: "Running", ValueType: "number", Unit: "km", Frequency: "daily",
		Visibility: visibility, Aggregation: "sum", Version: 1, CreatedAt: now, UpdatedAt: now,
	}
}

func newEntry(trackID string, value float64) *daymarkv1.Entry {
	now := timestamppb.Now()
	return &daymarkv1.Entry{
		Id: uuid.NewString(), TrackId: trackID, Value: value, RecordedAt: now,
		Revision: 1, CreatedAt: now, UpdatedAt: now,
	}
}

func (e *env) pushTrack(owner string, track *daymarkv1.Track) *daymarkv1.Track {
	e.t.Helper()
	res, err := e.as(owner).PushTrack(e.t.Context(), &daymarkv1.PushTrackRequest{Track: track})
	require.NoError(e.t, err)
	return res.GetTrack()
}

func (e *env) pushEntry(author string, entry *daymarkv1.Entry) *daymarkv1.Entry {
	e.t.Helper()
	res, err := e.as(author).PushEntry(e.t.Context(), &daymarkv1.PushEntryRequest{Entry: entry})
	require.NoError(e.t, err)
	return res.GetEntry()
}

func (e *env) pull(profile string, since *timestamppb.Timestamp) *daymarkv1.PullChangesResponse {
	e.t.Helper()
	res, err := e.as(profile).PullChanges(e.t.Context(), &daymarkv1.PullChangesRequest{Since: since})
	require.NoError(e.t, err)
	return res
}

// refused checks the code and the SQLSTATE the app decides on.
func refused(t *testing.T, err error, code connect.Code, sqlState string) {
	t.Helper()
	var ce *connect.Error
	require.ErrorAs(t, err, &ce)
	require.Equal(t, code, ce.Code(), "%v", err)
	require.Len(t, ce.Details(), 1)
	info := &daymarkv1.ErrorInfo{}
	require.Equal(t, "daymark.v1.ErrorInfo", ce.Details()[0].Type)
	require.NoError(t, proto.Unmarshal(ce.Details()[0].Value, info))
	require.Equal(t, sqlState, info.GetReason())
}

func (s *Suite) TestCallerMustBeSignedIn() {
	s.run(func(t *testing.T, e *env) {
		for _, token := range []string{"", "expired", "anonymous"} {
			_, err := e.as(token).PullChanges(t.Context(), &daymarkv1.PullChangesRequest{})
			require.Equal(t, connect.CodeUnauthenticated, connect.CodeOf(err), "token %q: %v", token, err)
		}
	})
}

func (s *Suite) TestProfiles() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann", "bob")

		_, err := e.as("bob").UpsertProfile(ctx, &daymarkv1.UpsertProfileRequest{
			Profile: &daymarkv1.Profile{Id: "ann", Username: proto.String("stolen")},
		})
		refused(t, err, connect.CodePermissionDenied, "42501")

		rankings := func() bool { return e.pull("ann", nil).GetProfiles()[0].GetInRankings() }
		require.True(t, rankings(), "taking part is the default")
		_, err = e.as("ann").UpsertProfile(ctx, &daymarkv1.UpsertProfileRequest{
			Profile: &daymarkv1.Profile{Id: "ann", Username: proto.String("ann"), InRankings: proto.Bool(false)},
		})
		require.NoError(t, err)
		require.False(t, rankings())
		e.signUp("ann")
		require.False(t, rankings(), "an unset consent keeps the opt-out")

		found, err := e.as("ann").SearchPeople(ctx, &daymarkv1.SearchPeopleRequest{Query: " @BO"})
		require.NoError(t, err)
		require.Len(t, found.GetPeople(), 1)
		require.Equal(t, "bob name", found.GetPeople()[0].GetDisplayName())
		for _, q := range []string{"", "%", "_", `\`} {
			found, err = e.as("ann").SearchPeople(ctx, &daymarkv1.SearchPeopleRequest{Query: q})
			require.NoError(t, err)
			require.Empty(t, found.GetPeople(), "query %q", q)
		}
	})
}

func (s *Suite) TestSync() {
	s.run(func(t *testing.T, e *env) {
		e.signUp("ann", "bob")
		track := e.pushTrack("ann", newTrack("personal"))
		require.Equal(t, "ann", track.GetOwnerId())
		require.True(t, track.GetInRankings())

		entry := newEntry(track.GetId(), 0)
		entry.Note = proto.String("")
		saved := e.pushEntry("ann", entry)
		require.Equal(t, "ann", saved.GetRecordedBy())
		require.Zero(t, saved.GetValue(), "zero is a value")
		require.NotNil(t, saved.Note, "an empty note is not a missing one")
		require.WithinDuration(t, entry.GetRecordedAt().AsTime(), saved.GetRecordedAt().AsTime(), time.Microsecond)

		entry.Value, entry.Revision = 7.25, 3
		require.InDelta(t, 7.25, e.pushEntry("ann", entry).GetValue(), 0)
		entry.Value, entry.Revision = 1, 2
		require.InDelta(t, 7.25, e.pushEntry("ann", entry).GetValue(), 0, "a stale revision is ignored")

		first := e.pull("ann", nil)
		require.Len(t, first.GetTracks(), 1)
		require.Len(t, first.GetEntries(), 1)
		require.Equal(t, "owner", first.GetMembers()[0].GetRole())
		require.Len(t, first.GetActivities(), 21)
		require.NotEmpty(t, first.GetActivities()[0].GetAggregations())

		next := e.pull("ann", first.GetServerTime())
		require.Empty(t, next.GetTracks())
		require.Empty(t, next.GetEntries())
		require.Empty(t, next.GetActivities())

		entry.Revision, entry.DeletedAt = 4, timestamppb.Now()
		e.pushEntry("ann", entry)
		next = e.pull("ann", first.GetServerTime())
		require.NotNil(t, next.GetEntries()[0].GetDeletedAt(), "deletes are sent as tombstones")

		require.Empty(t, e.pull("bob", nil).GetTracks(), "personal tracks stay private")
		_, err := e.as("bob").PushEntry(t.Context(), &daymarkv1.PushEntryRequest{Entry: newEntry(track.GetId(), 1)})
		refused(t, err, connect.CodePermissionDenied, "42501")
		_, err = e.as("bob").PushTrack(t.Context(), &daymarkv1.PushTrackRequest{Track: track})
		refused(t, err, connect.CodePermissionDenied, "42501")
	})
}

func (s *Suite) TestRefusals() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann")
		ann := e.as("ann")

		bad := newTrack("personal")
		bad.Id = "not-a-uuid"
		_, err := ann.PushTrack(ctx, &daymarkv1.PushTrackRequest{Track: bad})
		refused(t, err, connect.CodeInvalidArgument, "22P02")

		bad = newTrack("personal")
		bad.Frequency = "hourly"
		_, err = ann.PushTrack(ctx, &daymarkv1.PushTrackRequest{Track: bad})
		refused(t, err, connect.CodeInvalidArgument, "23514")

		_, err = ann.PushTrack(ctx, &daymarkv1.PushTrackRequest{})
		refused(t, err, connect.CodeInvalidArgument, "22P02")

		_, err = ann.PushEntryPlace(ctx, &daymarkv1.PushEntryPlaceRequest{
			Place: &daymarkv1.EntryPlace{EntryId: uuid.NewString(), CapturedAt: timestamppb.Now()},
		})
		refused(t, err, connect.CodeNotFound, "P0002")

		// No profile yet: the app retries, because the profile may be on its way.
		_, err = e.as("new").PushTrack(ctx, &daymarkv1.PushTrackRequest{Track: newTrack("personal")})
		refused(t, err, connect.CodeFailedPrecondition, "23503")
	})
}

func (s *Suite) TestFollowing() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann", "bob")
		track := e.pushTrack("ann", newTrack("public"))
		e.pushEntry("ann", newEntry(track.GetId(), 5))
		bob := e.as("bob")

		found, err := bob.DiscoverTracks(ctx, &daymarkv1.DiscoverTracksRequest{Query: "runn", Limit: 40})
		require.NoError(t, err)
		require.Len(t, found.GetTracks(), 1)
		require.Equal(t, "ann name", found.GetTracks()[0].GetOwnerName())
		require.NotNil(t, found.GetTracks()[0].GetLastEntryAt())
		found, err = bob.DiscoverTracks(ctx, &daymarkv1.DiscoverTracksRequest{Query: "chess", Limit: 40})
		require.NoError(t, err)
		require.Empty(t, found.GetTracks())

		_, err = bob.FollowTrack(ctx, &daymarkv1.FollowTrackRequest{TrackId: track.GetId()})
		require.NoError(t, err)
		_, err = bob.SetNotifications(ctx, &daymarkv1.SetNotificationsRequest{TrackId: track.GetId()})
		require.NoError(t, err)
		pulled := e.pull("bob", nil)
		require.Len(t, pulled.GetEntries(), 1)
		for _, m := range pulled.GetMembers() {
			require.Equal(t, m.GetUserId() == "ann", m.GetNotificationEnabled(), "only bob turned them off")
		}

		for range 2 {
			_, err = bob.LeaveTrack(ctx, &daymarkv1.LeaveTrackRequest{TrackId: track.GetId()})
			require.NoError(t, err)
		}
		require.Equal(t, []string{track.GetId()}, e.pull("bob", pulled.GetServerTime()).GetRevoked())

		_, err = e.as("ann").LeaveTrack(ctx, &daymarkv1.LeaveTrackRequest{TrackId: track.GetId()})
		refused(t, err, connect.CodePermissionDenied, "42501")
	})
}

func (s *Suite) TestSharing() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann", "bob", "cat")
		track := e.pushTrack("ann", newTrack("shared"))

		_, err := e.as("bob").FollowTrack(ctx, &daymarkv1.FollowTrackRequest{TrackId: track.GetId()})
		refused(t, err, connect.CodePermissionDenied, "42501")

		invite := func(code string, expires *timestamppb.Timestamp) *daymarkv1.CreateInvitationRequest {
			return &daymarkv1.CreateInvitationRequest{
				Id: uuid.NewString(), TrackId: track.GetId(), InviteCode: code, Role: "contributor", ExpiresAt: expires,
			}
		}
		_, err = e.as("bob").CreateInvitation(ctx, invite("bobsinvite", nil))
		refused(t, err, connect.CodePermissionDenied, "42501")
		good := invite("goodinvite", nil)
		for range 2 { // a retry after a lost answer
			_, err = e.as("ann").CreateInvitation(ctx, good)
			require.NoError(t, err)
		}
		_, err = e.as("ann").CreateInvitation(ctx, invite("goodinvite", nil))
		refused(t, err, connect.CodeAlreadyExists, "23505")
		_, err = e.as("ann").CreateInvitation(ctx, invite("expiredone", timestamppb.New(time.Now().Add(-time.Hour))))
		require.NoError(t, err)

		_, err = e.as("bob").RedeemInvitation(ctx, &daymarkv1.RedeemInvitationRequest{InviteCode: "expiredone"})
		refused(t, err, connect.CodeNotFound, "P0002")
		_, err = e.as("bob").PreviewInvitation(ctx, &daymarkv1.PreviewInvitationRequest{InviteCode: "expiredone"})
		refused(t, err, connect.CodeNotFound, "P0002")
		preview := func() *daymarkv1.PreviewInvitationResponse {
			res, previewErr := e.as("bob").PreviewInvitation(
				ctx, &daymarkv1.PreviewInvitationRequest{InviteCode: "goodinvite"})
			require.NoError(t, previewErr)
			return res
		}
		offered := preview()
		require.Equal(t, track.GetId(), offered.GetTrackId())
		require.Equal(t, track.GetName(), offered.GetTrackName())
		require.Equal(t, "ann", offered.GetOwnerId())
		require.Equal(t, "contributor", offered.GetRole())
		require.False(t, offered.GetJoined())
		require.Empty(t, e.pull("bob", nil).GetTracks(), "looking is not joining")

		joined, err := e.as("bob").RedeemInvitation(ctx, &daymarkv1.RedeemInvitationRequest{InviteCode: "goodinvite"})
		require.NoError(t, err)
		require.Equal(t, track.GetId(), joined.GetTrackId())
		require.True(t, preview().GetJoined())
		entry := newEntry(track.GetId(), 3)
		entry.Note = proto.String("private thought")
		e.pushEntry("bob", entry)

		add := &daymarkv1.AddMemberRequest{TrackId: track.GetId(), UserId: "cat", Role: "follower"}
		_, err = e.as("bob").AddMember(ctx, add)
		refused(t, err, connect.CodePermissionDenied, "42501")
		_, err = e.as("ann").AddMember(ctx, add)
		require.NoError(t, err)
		require.Len(t, e.pull("cat", nil).GetEntries(), 1)
		_, err = e.as("cat").PushEntry(ctx, &daymarkv1.PushEntryRequest{Entry: newEntry(track.GetId(), 1)})
		refused(t, err, connect.CodePermissionDenied, "42501")

		// A deleted entry no longer tells anyone what it said.
		entry.Revision, entry.DeletedAt = 2, timestamppb.Now()
		e.pushEntry("bob", entry)
		seen := e.pull("cat", nil).GetEntries()
		require.Len(t, seen, 1)
		require.NotNil(t, seen[0].GetDeletedAt())
		require.Zero(t, seen[0].GetValue())
		require.Empty(t, seen[0].GetNote())
		require.Empty(t, e.pull("bob", nil).GetEntries()[0].GetNote())

		// Nor by pushing an old revision of it on a track of one's own.
		own := e.pushTrack("cat", newTrack("personal"))
		stale := newEntry(own.GetId(), 1)
		stale.Id = entry.GetId()
		_, err = e.as("cat").PushEntry(ctx, &daymarkv1.PushEntryRequest{Entry: stale})
		refused(t, err, connect.CodePermissionDenied, "42501")

		// A contributor who left and is invited back to follow only follows.
		_, err = e.as("bob").LeaveTrack(ctx, &daymarkv1.LeaveTrackRequest{TrackId: track.GetId()})
		require.NoError(t, err)
		follow := invite("followonly", nil)
		follow.Role = "follower"
		_, err = e.as("ann").CreateInvitation(ctx, follow)
		require.NoError(t, err)
		_, err = e.as("bob").RedeemInvitation(ctx, &daymarkv1.RedeemInvitationRequest{InviteCode: "followonly"})
		require.NoError(t, err)
		_, err = e.as("bob").PushEntry(ctx, &daymarkv1.PushEntryRequest{Entry: newEntry(track.GetId(), 1)})
		refused(t, err, connect.CodePermissionDenied, "42501")
	})
}

func (s *Suite) TestBlocking() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann", "bob", "cat")
		anns := e.pushTrack("ann", newTrack("public"))
		bobs := e.pushTrack("bob", newTrack("public"))
		for person, track := range map[string]string{"bob": anns.GetId(), "ann": bobs.GetId(), "cat": anns.GetId()} {
			_, err := e.as(person).FollowTrack(ctx, &daymarkv1.FollowTrackRequest{TrackId: track})
			require.NoError(t, err)
		}
		e.pushEntry("ann", newEntry(anns.GetId(), 5))
		before := e.pull("bob", nil)
		require.Len(t, before.GetTracks(), 2)
		require.Empty(t, before.GetBlocked())

		block := &daymarkv1.SetBlockedRequest{UserId: "bob", Blocked: true}
		for range 2 { // a retry after a lost answer
			_, err := e.as("ann").SetBlocked(ctx, block)
			require.NoError(t, err)
		}
		// Both phones are told to drop the other's track, and only those.
		after := e.pull("bob", before.GetServerTime())
		require.Equal(t, []string{anns.GetId()}, after.GetRevoked())
		require.Empty(t, after.GetBlocked(), "bob is not told who blocked him")
		require.Equal(t, []string{bobs.GetId()}, e.pull("ann", before.GetServerTime()).GetRevoked())
		require.Equal(t, "bob", e.pull("ann", nil).GetBlocked()[0].GetId())
		require.Len(t, e.pull("cat", nil).GetTracks(), 1)

		for person, track := range map[string]string{"bob": anns.GetId(), "ann": bobs.GetId()} {
			_, err := e.as(person).FollowTrack(ctx, &daymarkv1.FollowTrackRequest{TrackId: track})
			refused(t, err, connect.CodePermissionDenied, "42501")
			found, err := e.as(person).DiscoverTracks(ctx, &daymarkv1.DiscoverTracksRequest{Limit: 10})
			require.NoError(t, err)
			require.Len(t, found.GetTracks(), 1, "only their own")
		}
		_, err := e.as("ann").AddMember(ctx, &daymarkv1.AddMemberRequest{
			TrackId: anns.GetId(), UserId: "bob", Role: "contributor",
		})
		refused(t, err, connect.CodePermissionDenied, "42501")
		_, err = e.as("ann").CreateInvitation(ctx, &daymarkv1.CreateInvitationRequest{
			Id: uuid.NewString(), TrackId: anns.GetId(), InviteCode: "openinvite", Role: "contributor",
		})
		require.NoError(t, err)
		_, err = e.as("bob").RedeemInvitation(ctx, &daymarkv1.RedeemInvitationRequest{InviteCode: "openinvite"})
		refused(t, err, connect.CodePermissionDenied, "42501")
		people, err := e.as("bob").SearchPeople(ctx, &daymarkv1.SearchPeopleRequest{Query: "ann"})
		require.NoError(t, err)
		require.Empty(t, people.GetPeople())

		_, err = e.as("ann").SetBlocked(ctx, &daymarkv1.SetBlockedRequest{UserId: "ann", Blocked: true})
		refused(t, err, connect.CodeInvalidArgument, "22023")

		// Lifting it restores nothing by itself, but following works again.
		block.Blocked = false
		_, err = e.as("ann").SetBlocked(ctx, block)
		require.NoError(t, err)
		require.Empty(t, e.pull("ann", nil).GetBlocked())
		_, err = e.as("bob").FollowTrack(ctx, &daymarkv1.FollowTrackRequest{TrackId: anns.GetId()})
		require.NoError(t, err)
		require.Len(t, e.pull("bob", after.GetServerTime()).GetEntries(), 1, "the history comes back")
	})
}

func (s *Suite) TestReporting() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann", "bob", "cat")
		track := e.pushTrack("ann", newTrack("public"))
		entry := e.pushEntry("ann", newEntry(track.GetId(), 5))
		hidden := e.pushTrack("ann", newTrack("personal"))

		report := func(r *daymarkv1.ReportRequest) error {
			r.Id = uuid.NewString()
			if r.GetReason() == "" {
				r.Reason = "spam"
			}
			_, err := e.as("bob").Report(ctx, r)
			return err
		}
		sent := &daymarkv1.ReportRequest{TrackId: proto.String(track.GetId()), Details: "Selling things"}
		require.NoError(t, report(sent))
		_, err := e.as("bob").Report(ctx, sent) // a retry after a lost answer
		require.NoError(t, err)
		require.NoError(t, report(&daymarkv1.ReportRequest{EntryId: proto.String(entry.GetId())}))
		require.NoError(t, report(&daymarkv1.ReportRequest{UserId: proto.String("ann")}))

		refused(t, report(&daymarkv1.ReportRequest{TrackId: proto.String(hidden.GetId())}),
			connect.CodePermissionDenied, "42501")
		refused(t, report(&daymarkv1.ReportRequest{TrackId: proto.String(uuid.NewString())}),
			connect.CodePermissionDenied, "42501")
		refused(t, report(&daymarkv1.ReportRequest{}), connect.CodeInvalidArgument, "22023")
		refused(t, report(&daymarkv1.ReportRequest{UserId: proto.String("bob")}),
			connect.CodeInvalidArgument, "22023")
		refused(t, report(&daymarkv1.ReportRequest{UserId: proto.String("ann"), Reason: "dislike"}),
			connect.CodeInvalidArgument, "23514")

		// A block sent first must not lose the report.
		_, err = e.as("bob").SetBlocked(ctx, &daymarkv1.SetBlockedRequest{UserId: "ann", Blocked: true})
		require.NoError(t, err)
		require.NoError(t, report(&daymarkv1.ReportRequest{TrackId: proto.String(track.GetId())}))
	})
}

func (s *Suite) TestActivitiesAndPlaces() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		people := []string{"ann", "bob", "cat", "dan", "eve", "fay"}
		e.signUp(people...)
		ann := e.as("ann")

		req := &daymarkv1.CreateActivityRequest{
			Name: "Rowing", ValueType: "number", Unit: "km", Aggregations: []string{"sum", "max"}, Better: "higher",
		}
		created, err := ann.CreateActivity(ctx, req)
		require.NoError(t, err)
		activity := created.GetActivity()
		require.Equal(t, []string{"sum", "max"}, activity.GetAggregations())
		require.Equal(t, "community", activity.GetStatus())
		again, err := e.as("bob").CreateActivity(ctx, req)
		require.NoError(t, err)
		require.Equal(t, activity.GetId(), again.GetActivity().GetId())
		req.Unit = "mi"
		_, err = ann.CreateActivity(ctx, req)
		refused(t, err, connect.CodeInvalidArgument, "22023")

		for i, person := range people {
			track := newTrack("personal")
			track.ActivityId = proto.String(activity.GetId())
			e.pushTrack(person, track)
			entry := e.pushEntry(person, newEntry(track.GetId(), float64(i+1)))
			_, err = e.as(person).PushEntryPlace(ctx, &daymarkv1.PushEntryPlaceRequest{Place: &daymarkv1.EntryPlace{
				EntryId: entry.GetId(), CountryCode: proto.String("ke"), CapturedAt: timestamppb.Now(),
			}})
			require.NoError(t, err)
		}
		places := e.pull("ann", nil).GetEntryPlaces()
		require.Len(t, places, 1, "places are private")
		require.Equal(t, "KE", places[0].GetCountryCode())

		ranking := &daymarkv1.GetActivityRankingRequest{
			ActivityId: activity.GetId(), Period: "year",
			Anchor: time.Now().UTC().Format(time.DateOnly), Aggregation: "sum",
		}
		got, err := ann.GetActivityRanking(ctx, ranking)
		require.NoError(t, err)
		require.EqualValues(t, 6, got.GetWorld().GetParticipants())
		require.EqualValues(t, 6, got.GetWorld().GetMyRank())
		require.Nil(t, got.GetWorld().TopValue, "hidden below 20 others")
		require.Equal(t, "KE", got.GetCountry().GetName())
		require.Nil(t, got.GetTown(), "no town was recorded")
		ranking.Anchor = "not a date"
		_, err = ann.GetActivityRanking(ctx, ranking)
		refused(t, err, connect.CodeInvalidArgument, "22007")
	})
}

// Callers share pooled connections, so one caller's identity must never
// outlive their transaction, including one that failed.
func (s *Suite) TestCallersDoNotLeakIntoEachOther() {
	s.run(func(t *testing.T, e *env) {
		people := []string{"ann", "bob", "cat", "dan"}
		e.signUp(people...)
		for _, p := range people {
			e.pushTrack(p, newTrack("personal"))
		}
		done := make(chan error, len(people))
		for _, p := range people {
			go func() { done <- pullRepeatedly(t.Context(), e.as(p), p) }()
		}
		for range people {
			require.NoError(t, <-done)
		}
	})
}

func pullRepeatedly(ctx context.Context, client daymarkv1connect.DaymarkServiceClient, profile string) error {
	for range 40 {
		// Refused, which leaves the transaction aborted before rollback.
		if _, err := client.PushTrack(ctx, &daymarkv1.PushTrackRequest{}); err == nil {
			return errors.New("an empty track was accepted")
		}
		res, err := client.PullChanges(ctx, &daymarkv1.PullChangesRequest{})
		if err != nil {
			return err
		}
		if len(res.GetTracks()) != 1 || res.GetTracks()[0].GetOwnerId() != profile {
			return errors.New(profile + " saw someone else's tracks")
		}
	}
	return nil
}

func (s *Suite) TestDeletion() {
	s.run(func(t *testing.T, e *env) {
		ctx := t.Context()
		e.signUp("ann", "bob")
		track := e.pushTrack("ann", newTrack("public"))
		_, err := e.as("bob").FollowTrack(ctx, &daymarkv1.FollowTrackRequest{TrackId: track.GetId()})
		require.NoError(t, err)
		e.pushEntry("ann", newEntry(track.GetId(), 5))
		old := newEntry(track.GetId(), 6)
		old.RecordedAt = timestamppb.New(time.Now().AddDate(-1, 0, 0))
		e.pushEntry("ann", old)

		_, err = e.as("ann").DeleteData(ctx, &daymarkv1.DeleteDataRequest{})
		refused(t, err, connect.CodeInvalidArgument, "22023")
		gone, err := e.as("ann").DeleteData(ctx, &daymarkv1.DeleteDataRequest{
			What: "entries", TrackId: proto.String(track.GetId()),
			RecordedTo: timestamppb.New(time.Now().AddDate(0, -1, 0)),
		})
		require.NoError(t, err)
		require.EqualValues(t, 1, gone.GetEntries())
		for _, entry := range e.pull("bob", nil).GetEntries() {
			require.Equal(t, entry.GetId() == old.GetId(), entry.GetDeletedAt() != nil)
		}

		_, err = e.as("ann").DeleteAccount(ctx, &daymarkv1.DeleteAccountRequest{})
		require.NoError(t, err)
		require.Contains(t, e.pull("bob", nil).GetRevoked(), track.GetId())
	})
}

// App 1.2.0 refuses compressed replies, yet its HTTP client always offers gzip.
func (s *Suite) TestRepliesAreNotCompressed() {
	s.run(func(t *testing.T, e *env) {
		body, err := proto.Marshal(&daymarkv1.UpsertProfileRequest{Profile: &daymarkv1.Profile{Id: "ann"}})
		require.NoError(t, err)
		req, err := http.NewRequestWithContext(t.Context(), http.MethodPost,
			e.url+"/daymark.v1.DaymarkService/UpsertProfile", bytes.NewReader(body))
		require.NoError(t, err)
		req.Header.Set("Content-Type", "application/proto")
		req.Header.Set("Accept-Encoding", "gzip")
		res, err := (&tokenClient{token: "ann"}).Do(req)
		require.NoError(t, err)
		defer func() { _ = res.Body.Close() }()
		require.Equal(t, http.StatusOK, res.StatusCode)
		require.Empty(t, res.Header.Get("Content-Encoding"))
	})
}
