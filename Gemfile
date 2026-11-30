source "https://rubygems.org"

gem "rails", "~> 8.1.4", ">= 8.1.4.1"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"
gem "tzinfo-data", platforms: %i[ windows jruby ]
gem "bootsnap", require: false

# Auth
gem "devise"
gem "devise-jwt"

# API
gem "rack-cors"
gem "blueprinter"

# Background jobs
gem "sidekiq"
gem "sidekiq-throttled"
gem "redis"

# HTTP client
gem "faraday"
gem "faraday-retry"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false

  gem "rspec-rails"
  gem "factory_bot_rails"
  gem "faker"
end

group :test do
  gem "shoulda-matchers"
  gem "webmock"
  gem "vcr"
  gem "database_cleaner-active_record"
end
