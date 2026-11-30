Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins Rails.configuration.x.frontend_url

    resource "*",
      headers: :any,
      expose: [ "Authorization" ],
      methods: %i[get post put patch delete options head]
  end
end
