package main

import (
	"context"
	"errors"

	"github.com/pitabwire/frame/v3"
	"github.com/pitabwire/frame/v3/config"
	"github.com/pitabwire/frame/v3/datastore"
	"github.com/pitabwire/frame/v3/setup"
	"github.com/pitabwire/util"

	appconfig "github.com/stawilabs/daymark/apps/default/config"
	"github.com/stawilabs/daymark/apps/default/service/handlers"
	"github.com/stawilabs/daymark/apps/default/service/repository"
)

const migrationsDir = "migrations/0001"

func main() {
	ctx := context.Background()

	cfg, err := config.LoadWithOIDC[appconfig.Config](ctx)
	if err != nil {
		util.Log(ctx).WithError(err).Fatal("failed to load configuration")
	}

	ctx, svc := frame.NewServiceWithContext(ctx,
		frame.WithName("daymark"),
		frame.WithConfig(&cfg),
		frame.WithDatastore(),
	)
	defer svc.Stop(ctx)

	// Setup process (argv "setup"): migrate, then exit.
	svc.Setup().RegisterFunc(setup.NameMigrate, func(ctx context.Context) error {
		return repository.Migrate(ctx, svc.DatastoreManager(), migrationsDir)
	})
	if frame.ShouldRunSetup(&cfg) {
		if setupErr := svc.RunSetupForProcess(ctx, &cfg); setupErr != nil {
			util.Log(ctx).WithError(setupErr).Fatal("setup failed")
		}
		util.Log(ctx).Info("setup complete")
		return
	}

	store := repository.NewStore(svc.DatastoreManager().GetPool(ctx, datastore.DefaultPoolName))
	server, err := handlers.NewServer(ctx, store, svc.SecurityManager().GetAuthenticator(ctx))
	if err != nil {
		util.Log(ctx).WithError(err).Fatal("could not build the API server")
	}

	svc.Init(ctx,
		frame.WithHTTPRequestTimeout(cfg.HTTPRequestTimeout),
		frame.WithHTTPHandler(server),
	)
	// A normal stop (SIGTERM) ends Run with context.Canceled.
	if runErr := svc.Run(ctx, ""); runErr != nil && !errors.Is(runErr, context.Canceled) {
		util.Log(ctx).WithError(runErr).Fatal("service stopped with error")
	}
}
