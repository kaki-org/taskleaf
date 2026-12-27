# frozen_string_literal: true

# pack_public: true

class ApplicationController < ActionController::Base
  include NullCharacterRejectable

  MAX_PAGE = 1_000_000

  layout 'inertia'
  helper_method :current_user
  before_action :login_required

  inertia_share do
    { current_user: current_user&.slice(:id, :name, :admin) }
  end

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  # 桁あふれする値を渡すと OFFSET が bigint に収まらず 500 になるため、上限を設ける
  def page_param
    params[:page].to_s.to_i.clamp(1, MAX_PAGE)
  end

  def login_required
    redirect_to login_url unless current_user
  end
end
