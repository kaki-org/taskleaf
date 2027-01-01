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
    return unless session[:user_id]

    @current_user ||= User.find_by(id: session[:user_id])&.then do |user|
      user if user.session_fingerprint == session[:user_fingerprint]
    end
  end

  # パスワードを変えると user_fingerprint が合わなくなり、発行済みのセッションは無効になる
  def store_user_in_session(user)
    session[:user_id] = user.id
    session[:user_fingerprint] = user.session_fingerprint
  end

  # 桁あふれする値を渡すと OFFSET が bigint に収まらず 500 になるため、上限を設ける
  def page_param
    params[:page].to_s.to_i.clamp(1, MAX_PAGE)
  end

  # 画面に出す日時。例: 2026/12/30 22:07
  def display_time(time)
    I18n.l(time, format: :long)
  end

  def login_required
    redirect_to login_url unless current_user
  end
end
