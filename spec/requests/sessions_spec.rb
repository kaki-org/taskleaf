# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Sessions' do
  describe 'GET /sessions/new' do
    before { get '/login' }

    it 'okが表示されること' do
      expect(response).to have_http_status :ok
    end

    it 'ログイン画面が表示されること' do
      expect_inertia.to render_component 'Sessions/New'
    end

    it 'あいさつ文を渡すこと' do
      expect_inertia.to have_props(greeting: 'こんにちわ')
    end
  end

  describe 'POST /sessions' do
    let(:user) { create(:user, email: 'admin@example.com', password: 'password') }

    context 'パラメータが正常な場合' do
      before { post '/login', params: { session: { email: user.email, password: user.password } } }

      it 'root_pathへリダイレクトされること' do
        expect(response).to redirect_to root_path
      end

      it 'ログインできること' do
        expect(session[:user_id]).to eq user.id
      end
    end

    context 'ログイン前からセッション値が設定されている場合' do
      before do
        # 画面を描画せず、ログイン前のセッションを発行する
        delete '/logout'
        session[:before_login] = 'value'
      end

      it '既存セッションを破棄してからログインすること' do
        old_session_id = session.id.to_s

        post '/login', params: { session: { email: user.email, password: user.password } }

        expect(session[:user_id]).to eq user.id
        expect(session[:before_login]).to be_nil
        expect(session.id.to_s).not_to eq old_session_id
        expect(flash[:notice]).to eq I18n.t('login_success')
      end
    end

    context 'パラメータが異常な場合' do
      before { post '/login', params: { session: { email: user.email, password: 'invalid_password' } } }

      it 'ログイン画面へリダイレクトされること' do
        expect(response).to redirect_to login_path
      end

      it 'ログイン失敗のメッセージを返すこと' do
        expect(flash[:alert]).to eq I18n.t('login_failed')
      end

      it 'ログインできないこと' do
        expect(session[:user_id]).to be_nil
      end
    end

    context 'NUL文字を含む場合' do
      it 'パスワードに含まれても400を返しログインさせないこと' do
        post '/login', params: { session: { email: user.email, password: "pass\0word" } }
        expect(response).to have_http_status(:bad_request)
        expect(session[:user_id]).to be_nil
      end

      it 'メールアドレスに含まれても400を返しログインさせないこと' do
        post '/login', params: { session: { email: "a\0#{user.email}", password: 'password' } }
        expect(response).to have_http_status(:bad_request)
        expect(session[:user_id]).to be_nil
      end
    end
  end

  describe 'DELETE /sessions' do
    let(:user) { create(:user, email: 'admin@example.com', password: 'password') }

    before do
      post '/login', params: { session: { email: user.email, password: user.password } }
      delete '/logout'
    end

    it 'root_pathへリダイレクトされること' do
      expect(response).to redirect_to root_path
    end

    it 'ログアウトできること' do
      expect(session[:user_id]).to be_nil
    end
  end
end
