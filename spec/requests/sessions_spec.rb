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

    context '登録時と大文字・小文字が違うメールアドレスの場合' do
      it 'ログインできること' do
        post '/login', params: { session: { email: user.email.upcase, password: 'password' } }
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

    context 'ログインを繰り返し試行した場合' do
      # テスト環境の cache_store は null_store で回数を数えないため、数えられるストアに処理を移す
      let(:store) { ActiveSupport::Cache::MemoryStore.new }

      before { allow(Rails.cache).to receive(:increment) { |*args, **options| store.increment(*args, **options) } }

      def attempt_login(password, headers = {})
        post '/login', params: { session: { email: user.email, password: } }, headers:
      end

      it '10回目までは正しいパスワードでログインできること' do
        9.times { attempt_login('invalid_password') }
        attempt_login('password')

        expect(response).to redirect_to root_path
        expect(session[:user_id]).to eq user.id
      end

      it '11回目は正しいパスワードでも拒否し、ログイン画面へ戻すこと' do
        10.times { attempt_login('invalid_password') }
        attempt_login('password')

        expect(response).to redirect_to login_path
        expect(flash[:alert]).to eq I18n.t('login_rate_limited')
        expect(session[:user_id]).to be_nil
      end

      it '3分経つと再びログインできること' do
        10.times { attempt_login('invalid_password') }

        travel(3.minutes + 1.second) { attempt_login('password') }

        expect(session[:user_id]).to eq user.id
      end

      it '同じプロキシを経由していても、利用者のIPごとに数えること' do
        proxy = { 'X-Forwarded-For' => '104.22.17.40' }
        10.times { attempt_login('invalid_password', proxy.merge('CF-Connecting-IP' => '203.0.113.1')) }

        attempt_login('password', proxy.merge('CF-Connecting-IP' => '203.0.113.1'))
        expect(session[:user_id]).to be_nil

        attempt_login('password', proxy.merge('CF-Connecting-IP' => '203.0.113.2'))
        expect(session[:user_id]).to eq user.id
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

  describe 'ログイン後のパスワード変更' do
    let(:user) { create(:admin, password: 'password') }
    let(:other_browser) { open_session }

    before do
      [self, other_browser].each do |browser|
        browser.post '/login', params: { session: { email: user.email, password: 'password' } }
      end
    end

    context '自分のパスワードを変更した場合' do
      before do
        patch "/admin/users/#{user.id}", params: { user: { password: 'newpassword', password_confirmation: 'newpassword' } }
      end

      it 'ほかのブラウザはログイン画面へリダイレクトされること' do
        other_browser.get '/tasks'
        expect(other_browser.response.location).to eq login_url
      end

      it '変更したブラウザはログインしたままであること' do
        get '/tasks'
        expect(response).to have_http_status(:ok)
      end
    end

    context 'ほかの管理者がパスワードを変更した場合' do
      it '変更されたユーザーだけがログイン画面へリダイレクトされること' do
        admin = create(:admin, password: 'password')
        post '/login', params: { session: { email: admin.email, password: 'password' } }
        patch "/admin/users/#{user.id}", params: { user: { password: 'newpassword', password_confirmation: 'newpassword' } }

        get '/tasks'
        expect(response).to have_http_status(:ok)
        other_browser.get '/tasks'
        expect(other_browser.response.location).to eq login_url
      end
    end

    context 'パスワード以外を変更した場合' do
      it 'ほかのブラウザもログインしたままであること' do
        patch "/admin/users/#{user.id}", params: { user: { name: '新しい名前' } }

        other_browser.get '/tasks'
        expect(other_browser.response).to have_http_status(:ok)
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
