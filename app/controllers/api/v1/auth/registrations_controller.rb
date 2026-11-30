module Api
  module V1
    module Auth
      class RegistrationsController < Devise::RegistrationsController
        respond_to :json

        private

        def sign_up_params
          params.expect(user: %i[email password password_confirmation])
        end

        def respond_with(resource, _opts = {})
          if resource.persisted?
            render json: UserSerializer.render(resource), status: :created
          else
            render json: { error: "Validation failed", details: resource.errors.to_hash }, status: :unprocessable_entity
          end
        end
      end
    end
  end
end
