package handlers

import (
	"context"
	"fmt"
	"net/http"

	"connectrpc.com/connect/v2"
	"connectrpc.com/connect/v2/connecthttp"
	"github.com/pitabwire/frame/v3/security"
	connectinterceptors "github.com/pitabwire/frame/v3/security/interceptors/connect"

	"github.com/stawilabs/daymark/apps/default/service/repository"
	"github.com/stawilabs/daymark/gen/go/daymark/v1/daymarkv1connect"
)

// maxRequestBytes is far above the largest single row a client sends.
const maxRequestBytes = 256 << 10

// NewServer serves the API over HTTP. Every procedure requires a token that
// authenticator accepts.
func NewServer(
	ctx context.Context, store *repository.Store, authenticator security.Authenticator,
) (http.Handler, error) {
	interceptors, err := connectinterceptors.DefaultList(ctx, authenticator)
	if err != nil {
		return nil, fmt.Errorf("configure interceptors: %w", err)
	}
	server := connect.NewServer(interceptors...)
	daymarkv1connect.RegisterDaymarkServiceHandler(server, NewDaymark(store))

	mux := http.NewServeMux()
	// No compression: app 1.2.0 refuses compressed replies, although its HTTP
	// client has unpacked them.
	connecthttp.Mount(mux, server,
		connecthttp.WithReadMaxBytes(maxRequestBytes), connecthttp.WithCompressors())
	return mux, nil
}
