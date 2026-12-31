# frozen_string_literal: true

module LoginMacros
  def save_user_session(user)
    session[:user_id] = user.id
    session[:user_fingerprint] = user.session_fingerprint
  end
end
