# The SPA starts the flow with a plain link, so the request phase must accept GET.
# The callback is still protected by OmniAuth's `state` parameter (kept in the session cookie).
OmniAuth.config.allowed_request_methods = %i[get]
OmniAuth.config.silence_get_warning = true
