package config

import (
	"time"

	"github.com/pitabwire/frame/v3/config"
)

// Config is the Daymark service configuration. Everything else comes from
// Frame's defaults.
type Config struct {
	config.ConfigurationDefault

	// HTTPRequestTimeout bounds every inbound API request.
	HTTPRequestTimeout time.Duration `env:"HTTP_REQUEST_TIMEOUT" envDefault:"30s"`
}
