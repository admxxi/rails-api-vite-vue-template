module Api
  module V1
    module Auth
      class OmniauthCallbacksController < Devise::OmniauthCallbacksController
        def google_oauth2
          user = User.from_omniauth(request.env["omniauth.auth"])

          if user
            token, _payload = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
            redirect_to_frontend(token: token)
          else
            redirect_to_frontend(error: "oauth_failed")
          end
        end

        def failure
          redirect_to_frontend(error: "oauth_failed")
        end

        private

        # The token travels in the URL fragment so it never reaches server logs.
        def redirect_to_frontend(**params)
          redirect_to "#{Rails.configuration.x.frontend_url}/auth/callback##{params.to_query}", allow_other_host: true
        end
      end
    end
  end
end
