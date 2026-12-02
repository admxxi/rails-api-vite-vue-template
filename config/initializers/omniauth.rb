# The SPA starts the flow with a plain link, so the request phase must accept GET.
# The callback is still protected by OmniAuth's `state` parameter (kept in the session cookie).
OmniAuth.config.allowed_request_methods = %i[get]
OmniAuth.config.silence_get_warning = true

# Local development without Google credentials: SKIP_GOOGLE_AUTH=true makes OmniAuth skip the
# Google redirect and return a fake verified profile, so User.from_omniauth finds or creates it.
if ActiveModel::Type::Boolean.new.cast(ENV["SKIP_GOOGLE_AUTH"])
  raise "SKIP_GOOGLE_AUTH must not be enabled in production" if Rails.env.production?

  OmniAuth.config.test_mode = true
  OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
    provider: "google_oauth2",
    uid: "skip-google-auth",
    info: { email: "dev@example.com", email_verified: true }
  )
end
