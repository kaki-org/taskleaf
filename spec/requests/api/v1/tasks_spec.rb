# frozen_string_literal: true

require 'rails_helper'

describe 'タスクAPI' do
  let(:user) { create(:user) }

  let(:headers) { { 'Authorization' => "Bearer #{user.generate_token_for(:api)}" } }

  describe 'GET /api/v1/tasks/:id' do
    context '作成したタスクの場合' do
      let!(:task) { create(:task, name: 'メイラーSpecを書く', description: '送信したメールの内容を確認します', user:) }
      let(:params) do
        {
          task: {
            name: 'MailerSpecを書く',
            description: '送信したMailの内容を確認します'
          }, 'HTTP_ACCEPT' => 'application/vnd.tasks.v1'
        }
      end

      it 'タスク作成が200で返却される事' do
        get "/api/v1/tasks/#{task.id}", params: { 'HTTP_ACCEPT' => 'application/vnd.tasks.v1' }, headers: headers

        expect(response).to have_http_status(:success)
      end

      it '404 Not Foundが返却されること' do
        get '/api/v1/tasks/999999', params: { 'HTTP_ACCEPT' => 'application/vnd.tasks.v1' }, headers: headers
        expect(response).to have_http_status(:not_found)
      end

      it '作成したタスク名が返却される事' do
        get "/api/v1/tasks/#{task.id}", params: { 'HTTP_ACCEPT' => 'application/vnd.tasks.v1' }, headers: headers
        json = response.parsed_body
        expect(json['name']).to eq task.name
      end

      it '作成したタスク内容が返却される事' do
        get "/api/v1/tasks/#{task.id}", params: { 'HTTP_ACCEPT' => 'application/vnd.tasks.v1' }, headers: headers
        json = response.parsed_body
        expect(json['description']).to eq task.description
      end
    end

    describe 'PUT /api/v1/tasks/:id' do
      let(:task) { create(:task, user:) }

      it '作成したタスクの名前を更新すると200がかえってくること' do
        put("/api/v1/tasks/#{task.id}", params: { task: { name: 'MailerSpecを書く' } }, headers: headers)
        expect(response).to have_http_status(:success)
      end

      it '作成したタスクの名前を更新できる事' do
        put("/api/v1/tasks/#{task.id}", params: { task: { name: 'MailerSpecを書く' } }, headers: headers)
        json = response.parsed_body
        expect(json['name']).to eq 'MailerSpecを書く'
      end

      it '400 Bad Requestが返却されること' do
        put "/api/v1/tasks/#{task.id}", params: { task: { name: '' } }, headers: headers # 名前が空のパラメータを送信
        expect(response).to have_http_status(:bad_request)
      end

      it 'imageに不正な文字列を送ると400が返却されること' do
        put "/api/v1/tasks/#{task.id}", params: { task: { image: 'invalid' } }, headers: headers
        expect(response).to have_http_status(:bad_request)
        expect(response.parsed_body).to eq('error' => 'Invalid image')
      end

      it '404 Not Foundが返却されること' do
        put '/api/v1/tasks/999999', params: { task: { name: '無効なタスク' } }, headers: headers
        expect(response).to have_http_status(:not_found)
      end

      it '作成したタスクの説明を更新できる事' do
        put("/api/v1/tasks/#{task.id}", params: { task: { description: '送信したMailの内容を確認します' } }, headers: headers)
        expect(response).to have_http_status(:success)
      end

      it '作成したタスクの説明が更新される事' do
        put("/api/v1/tasks/#{task.id}", params: { task: { description: '送信したMailの内容を確認します' } }, headers: headers)
        json = response.parsed_body
        expect(json['id']).to eq task.id
      end

      it '作成したタスクの説明が正しく更新される事' do
        put("/api/v1/tasks/#{task.id}", params: { task: { description: '送信したMailの内容を確認します' } }, headers: headers)
        json = response.parsed_body
        expect(json['description']).to eq '送信したMailの内容を確認します'
      end
    end

    describe 'DELETE /api/v1/tasks/:id' do
      let(:task) { create(:task, user:) }

      it '作成したタスクを削除できる事' do
        delete "/api/v1/tasks/#{task.id}", headers: headers
        expect(response).to have_http_status(:success)
      end

      it '作成したタスクが削除される事' do
        delete "/api/v1/tasks/#{task.id}", headers: headers
        expect(Task.find_by(id: task.id)).to be_nil
      end

      it '404 Not Foundが返却されること' do
        delete '/api/v1/tasks/999999', headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  context '未ログインの場合' do
    let(:task) { create(:task, user:) }

    it 'GETで401とJSONのエラーが返却されること' do
      get "/api/v1/tasks/#{task.id}"
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq('error' => 'Unauthorized')
    end

    it 'PUTで401とJSONのエラーが返却されタスクが更新されないこと' do
      put "/api/v1/tasks/#{task.id}", params: { task: { name: '更新されない' } }
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq('error' => 'Unauthorized')
      expect(task.reload.name).not_to eq '更新されない'
    end

    it 'PATCHで401とJSONのエラーが返却されタスクが更新されないこと' do
      patch "/api/v1/tasks/#{task.id}", params: { task: { name: '更新されない' } }
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq('error' => 'Unauthorized')
      expect(task.reload.name).not_to eq '更新されない'
    end

    it 'DELETEで401とJSONのエラーが返却されタスクが削除されないこと' do
      delete "/api/v1/tasks/#{task.id}"
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq('error' => 'Unauthorized')
      expect(Task.exists?(task.id)).to be true
    end
  end

  context 'トークンが有効でない場合' do
    let(:task) { create(:task, user:) }

    it '不正なトークンでは401が返却されること' do
      get "/api/v1/tasks/#{task.id}", headers: { 'Authorization' => 'Bearer invalid' }
      expect(response).to have_http_status(:unauthorized)
    end

    it '期限切れのトークンでは401が返却されること' do
      headers
      travel_to(User::API_TOKEN_LIFETIME.from_now + 1.second) do
        get "/api/v1/tasks/#{task.id}", headers: headers
        expect(response).to have_http_status(:unauthorized)
      end
    end

    it 'パスワードを変更すると発行済みのトークンでは401が返却されること' do
      headers
      user.update!(password: 'new-password')
      get "/api/v1/tasks/#{task.id}", headers: headers
      expect(response).to have_http_status(:unauthorized)
    end

    it '画面のログインセッションだけでは401が返却されること' do
      post '/login', params: { session: { email: user.email, password: 'password' } }
      get "/api/v1/tasks/#{task.id}"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  context '他ユーザーのタスクの場合' do
    it '404 Not Foundが返却されること' do
      get "/api/v1/tasks/#{create(:task).id}", headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
