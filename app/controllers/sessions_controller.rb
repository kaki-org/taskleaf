# frozen_string_literal: true

class SessionsController < ApplicationController
  include ClientIpIdentifiable

  skip_before_action :login_required
  rate_limit to: 10, within: 3.minutes, by: -> { client_ip }, only: :create, with: -> { redirect_to login_url, alert: I18n.t('login_rate_limited') }

  def new
    render inertia: 'Sessions/New', props: { greeting: I18n.t('hello') }
  end

  def create
    user = User.authenticate_by_credentials(email: session_params[:email], password: session_params[:password])

    if user
      reset_session
      session[:user_id] = user.id
      redirect_to root_url, notice: I18n.t('login_success')
    else
      redirect_to login_url, alert: I18n.t('login_failed')
    end
  end

  def destroy
    reset_session
    respond_to do |format|
      # status: :see_other が必須！！
      format.html { redirect_to root_url, notice: I18n.t('logout_success'), status: :see_other }
      format.json { head :no_content }
    end
  end

  private

  def session_params
    params.expect(session: %i[email password])
  end
end
