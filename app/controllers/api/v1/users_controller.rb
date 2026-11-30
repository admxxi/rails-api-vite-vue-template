module Api
  module V1
    class UsersController < BaseController
      def show
        render json: UserSerializer.render(current_user)
      end

      def update
        current_user.update!(user_params)
        render json: UserSerializer.render(current_user)
      end

      private

      def user_params
        params.expect(user: %i[email])
      end
    end
  end
end
