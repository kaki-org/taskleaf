# frozen_string_literal: true

module Api
  module V1
    # メールアドレスとパスワードを API トークンに引き換える
    class SessionsController < BaseController
      include ClientIpIdentifiable

      skip_before_action :login_required
      rate_limit to: 10, within: 3.minutes, by: -> { client_ip }, only: :create,
                 with: -> { render json: { error: 'Too many requests' }, status: :too_many_requests }

      def create
        user = User.authenticate_by_credentials(email: session_params[:email], password: session_params[:password])

        if user
          render json: { token: user.generate_token_for(:api), expires_in: User::API_TOKEN_LIFETIME.to_i }, status: :created
        else
          render json: { error: 'Unauthorized' }, status: :unauthorized
        end
      end

      private

      def session_params
        params.expect(session: %i[email password])
      end
    end
  end
end
