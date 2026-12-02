redis_config = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
# Heroku Redis serves rediss:// with a self-signed certificate.
redis_config[:ssl_params] = { verify_mode: OpenSSL::SSL::VERIFY_NONE } if redis_config[:url].start_with?("rediss://")

Sidekiq.configure_server { |config| config.redis = redis_config }
Sidekiq.configure_client { |config| config.redis = redis_config }
