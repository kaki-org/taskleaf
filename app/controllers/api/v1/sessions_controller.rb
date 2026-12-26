# frozen_string_literal: true

module Api
  module V1
    # メールアドレスとパスワードを API トークンに引き換える
    class SessionsController < BaseController
      skip_before_action :login_required
      rate_limit to: 10, within: 3.minutes, only: :create, with: -> { render json: { error: 'Too many requests' }, status: :too_many_requests }

      def create
        user = authenticated_user

        if user
          render json: { token: user.generate_token_for(:api), expires_in: User::API_TOKEN_LIFETIME.to_i }, status: :created
        else
          render json: { error: 'Unauthorized' }, status: :unauthorized
        end
      end

      private

      def authenticated_user
        email, password = session_params.values_at(:email, :password).map(&:to_s)
        # NUL 文字は bcrypt と PostgreSQL が例外にするため、一致しない資格情報として扱う
        return if [email, password].any? { |value| value.include?("\0") }

        User.authenticate_by(email:, password:)
      end

      def session_params
        params.expect(session: %i[email password])
      end
    end
  end
end
