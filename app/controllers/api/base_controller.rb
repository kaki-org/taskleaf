# frozen_string_literal: true

module Api
  # Authorization: Bearer <token> で認証する API の基底クラス
  # Cookie のセッションを使わないため、CSRF 検証は不要
  class BaseController < ActionController::API
    include ActionController::HttpAuthentication::Token::ControllerMethods
    include NullCharacterRejectable

    before_action :login_required

    private

    def current_user
      @current_user ||= authenticate_with_http_token { |token, _options| User.find_by_token_for(:api, token) }
    end

    def login_required
      render json: { error: 'Unauthorized' }, status: :unauthorized unless current_user
    end
  end
end
