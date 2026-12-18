package repository

import (
	"context"
	"fmt"
	"path/filepath"

	"github.com/pitabwire/frame/v3/datastore"
)

// Migrate runs the SQL files in dir that have not been applied yet.
func Migrate(ctx context.Context, dm datastore.Manager, dir string) error {
	// Frame treats a missing or empty directory as nothing to do; for this
	// service that always means a wrong path, so fail the setup instead.
	files, err := filepath.Glob(filepath.Join(dir, "*.sql"))
	if err != nil || len(files) == 0 {
		return fmt.Errorf("no migrations found in %q", dir)
	}
	if err = dm.Migrate(ctx, dm.GetPool(ctx, datastore.DefaultPoolName), dir); err != nil {
		return fmt.Errorf("run migrations: %w", err)
	}
	return nil
}
