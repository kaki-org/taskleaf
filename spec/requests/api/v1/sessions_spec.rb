# frozen_string_literal: true

require 'rails_helper'

describe 'APIトークンの発行' do
  let(:user) { create(:user, password: 'password') }

  context 'メールアドレスとパスワードが正しい場合' do
    before { post '/api/v1/session', params: { session: { email: user.email, password: 'password' } } }

    it 'トークンと有効期間が返却されること' do
      expect(response).to have_http_status(:created)
      expect(response.parsed_body['expires_in']).to eq 24.hours.to_i
    end

    it '発行されたトークンでタスクを参照できること' do
      get "/api/v1/tasks/#{user.tasks.first.id}", headers: { 'Authorization' => "Bearer #{response.parsed_body['token']}" }
      expect(response).to have_http_status(:ok)
    end
  end

  context '登録時と大文字・小文字が違うメールアドレスの場合' do
    it 'トークンが返却されること' do
      post '/api/v1/session', params: { session: { email: user.email.upcase, password: 'password' } }
      expect(response).to have_http_status(:created)
    end
  end

  context 'パスワードが誤っている場合' do
    it '401が返却されること' do
      post '/api/v1/session', params: { session: { email: user.email, password: 'invalid' } }
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq('error' => 'Unauthorized')
    end
  end

  context 'NUL文字を含む場合' do
    it 'パスワードに含まれても400が返却されること' do
      post '/api/v1/session', params: { session: { email: user.email, password: "pass\0word" } }, as: :json
      expect(response).to have_http_status(:bad_request)
    end

    it 'メールアドレスに含まれても400が返却されること' do
      post '/api/v1/session', params: { session: { email: "a\0#{user.email}", password: 'password' } }, as: :json
      expect(response).to have_http_status(:bad_request)
    end
  end

  context '試行回数の上限を超えた場合' do
    # テスト環境の cache_store は null_store で回数を数えないため、数えた結果を差し替える
    before { allow(Rails.cache).to receive(:increment).and_return(11) }

    it '429が返却されること' do
      post '/api/v1/session', params: { session: { email: user.email, password: 'password' } }
      expect(response).to have_http_status(:too_many_requests)
    end

    it 'プロキシのIPではなく利用者のIPで数えること' do
      expect(Rails.cache).to receive(:increment).with('rate-limit:api/v1/sessions:203.0.113.1', 1, expires_in: 3.minutes)

      post '/api/v1/session', params: { session: { email: user.email, password: 'password' } },
                              headers: { 'X-Forwarded-For' => '104.22.17.40', 'CF-Connecting-IP' => '203.0.113.1' }
    end
  end
end
