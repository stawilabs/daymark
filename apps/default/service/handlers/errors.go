package handlers

import (
	"context"
	"errors"

	"connectrpc.com/connect/v2"
	"connectrpc.com/connect/v2/connectproto"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/pitabwire/util"

	daymarkv1 "github.com/stawilabs/daymark/gen/go/daymark/v1"
)

const (
	classDataException      = "22"
	classIntegrityViolation = "23"
	sqlClassLength          = 2
)

// toAPI turns a repository error into what the client receives. Refusals
// raised by the database's rules keep their message and carry an ErrorInfo;
// anything else is a fault of ours, logged here and not described.
func toAPI(ctx context.Context, err error) error {
	if err == nil {
		return nil
	}
	if code, ok := contextCode(err); ok {
		return connect.NewError(code, "the request was interrupted").WithCause(err)
	}

	var pgErr *pgconn.PgError
	if errors.As(err, &pgErr) {
		if code, ok := refusalCode(pgErr.Code); ok {
			out := connect.NewError(code, pgErr.Message).WithCause(err)
			detail, detailErr := connectproto.NewErrorDetail(&daymarkv1.ErrorInfo{Reason: pgErr.Code})
			if detailErr != nil {
				util.Log(ctx).WithError(detailErr).Error("could not encode error detail")
				return out
			}
			return out.WithDetail(detail)
		}
	}

	util.Log(ctx).WithError(err).Error("request failed")
	return connect.NewError(connect.CodeInternal, "something went wrong").WithCause(err)
}

func contextCode(err error) (connect.Code, bool) {
	switch {
	case errors.Is(err, context.DeadlineExceeded):
		return connect.CodeDeadlineExceeded, true
	case errors.Is(err, context.Canceled):
		return connect.CodeCanceled, true
	}
	return 0, false
}

// refusalCode maps the SQLSTATEs the schema uses to refuse a request.
func refusalCode(sqlState string) (connect.Code, bool) {
	switch sqlState {
	case "42501": // insufficient_privilege: row level security or a guard
		return connect.CodePermissionDenied, true
	case "P0002": // no_data_found
		return connect.CodeNotFound, true
	case "23505": // unique_violation
		return connect.CodeAlreadyExists, true
	case "23503": // foreign_key_violation: the parent has not arrived yet
		return connect.CodeFailedPrecondition, true
	}
	if len(sqlState) < sqlClassLength {
		return 0, false
	}
	switch sqlState[:sqlClassLength] {
	case classDataException, classIntegrityViolation:
		return connect.CodeInvalidArgument, true
	}
	return 0, false
}
