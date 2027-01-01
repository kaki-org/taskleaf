# frozen_string_literal: true

require 'rails_helper'

describe 'admin/users' do
  include_context 'admin_userでログイン済みの時'

  let(:admin_user) { create(:user, admin: true, email: 'test@example.com', password: 'password') }
  let(:user) { create(:user, admin: false, email: 'test2@example.com', password: 'password') }

  describe 'GET /admin/users' do
    context 'ユーザー一覧に遷移したとき' do
      before { get '/admin/users' }

      it 'okがかえってくること' do
        expect(response).to have_http_status :ok
      end

      it 'ユーザーの一覧が取得できる事' do
        expect(response.body).to include(admin_user.name)
      end

      it '登録日時と更新日時を日本時間で渡す事' do
        user.update!(created_at: '2026-12-29T15:00:00Z', updated_at: '2026-12-30T13:07:30Z')
        get '/admin/users'
        expect(inertia.props[:users].find { |props| props[:id] == user.id }).to include(created_at: '2026/12/30 00:00', updated_at: '2026/12/30 22:07')
      end

      it '1ページに収まる場合、全てのユーザーが取得できる事' do
        create_list(:user, 3)
        get '/admin/users'
        expect(inertia.props[:users].size).to eq(User.count)
        expect_inertia.to have_props(pagination: { current_page: 1, total_pages: 1 })
      end

      it '1ページに収まらない場合、ページごとに取得できる事' do
        create_list(:user, Kaminari.config.default_per_page)
        get '/admin/users'
        expect(inertia.props[:users].size).to eq(Kaminari.config.default_per_page)

        get '/admin/users', params: { page: 2 }
        expect(inertia.props[:users].size).to eq(User.count - Kaminari.config.default_per_page)
        expect_inertia.to have_props(pagination: { current_page: 2, total_pages: 2 })
      end

      it '数値でないパラメータを送っても500にならない事' do
        get '/admin/users', params: { limit: 'abc', page: 'abc' }
        expect(response).to have_http_status :ok
      end

      it '桁あふれするページ番号を送っても500にならない事' do
        get '/admin/users', params: { page: '9' * 20 }
        expect(response).to have_http_status :ok
      end
    end

    context 'ユーザー詳細画面に遷移したとき' do
      context '存在するユーザーの場合' do
        before { get "/admin/users/#{user.id}" }

        it 'okがかえってくること' do
          expect(response).to have_http_status :ok
        end

        it '指定したIDのユーザーが正しく取得できる事' do
          expect(assigns(:user)).to eq(user)
        end

        it 'ユーザーの詳細情報がレスポンスに含まれている事' do
          expect(response.body).to include(user.name)
          expect(response.body).to include(user.email)
        end
      end

      context '存在しないユーザーの場合' do
        it '404が返ること' do
          get "/admin/users/#{User.last.id + 1}"
          expect(response.status).to eq 404
        end
      end
    end

    context 'ユーザー新規作成画面に遷移したとき' do
      before { get '/admin/users/new' }

      it 'okがかえってくること' do
        expect(response).to have_http_status :ok
      end

      it '新しいユーザーオブジェクトが作成されること' do
        expect(assigns(:user)).to be_a_new(User)
      end

      it 'ユーザー作成フォームが表示されること' do
        expect_inertia.to render_component 'Admin/Users/New'
      end
    end

    context 'ユーザー編集画面に遷移したとき' do
      before { get "/admin/users/#{user.id}/edit" }

      it 'okがかえってくること' do
        expect(response).to have_http_status :ok
      end

      it '指定したIDのユーザーが正しく取得されること' do
        expect(assigns(:user)).to eq(user)
      end

      it 'ユーザー編集フォームが表示されること' do
        expect_inertia.to render_component 'Admin/Users/Edit'
        expect_inertia.to have_props(user: { id: user.id, name: user.name, email: user.email, admin: user.admin })
      end
    end

    context 'ユーザー削除確認画面に遷移したとき' do
      context '他のユーザーを削除しようとする場合' do
        before { get "/admin/users/#{user.id}/confirm_destroy", params: { user_id: user.id } }

        it 'okがかえってくること' do
          expect(response).to have_http_status :ok
        end

        it '指定したIDのユーザーが正しく取得されること' do
          expect(assigns(:user)).to eq(user)
        end
      end

      context '自分自身を削除しようとする場合' do
        before { get "/admin/users/#{admin_user.id}/confirm_destroy", params: { user_id: admin_user.id } }

        it 'ユーザー一覧にリダイレクトされること' do
          expect(response).to redirect_to(admin_users_url)
        end

        it '適切なフラッシュメッセージが表示されること' do
          expect(flash[:notice]).to eq(I18n.t('cannot_delete_yourself'))
        end
      end
    end
  end

  describe 'POST /admin/users' do
    let(:valid_params) do
      {
        user: {
          name: 'ユーザーC',
          email: 'test3@example.com',
          password: 'password',
          password_confirmation: 'password'
        }
      }
    end

    let(:invalid_params) do
      {
        user: {
          name: '',
          email: 'test3@example.com',
          password: 'password',
          password_confirmation: 'password'
        }
      }
    end

    let(:duplicate_email_params) do
      {
        user: {
          name: 'ユーザーA',
          email: 'test@example.com',
          password: 'password',
          password_confirmation: 'password'
        }
      }
    end

    context '正常なパラメータの場合' do
      before { post('/admin/users', params: valid_params) }

      it 'foundがかえってくること' do
        expect(response).to have_http_status :found
      end

      it 'ユーザーが作成され、nameが正しいこと' do
        expect(User.last.name).to eq 'ユーザーC'
      end

      it 'ユーザーが作成され、emailが正しいこと' do
        expect(User.last.email).to eq 'test3@example.com'
      end

      it '詳細ページにリダイレクトすること' do
        expect(response).to redirect_to(admin_user_path(User.last))
      end

      it '正しいフラッシュメッセージが表示されること' do
        expect(flash[:notice]).to eq 'ユーザー「ユーザーC」を登録しました'
      end
    end

    context '不正なパラメータの場合' do
      context '必須項目が空の場合' do
        before { post('/admin/users', params: invalid_params) }

        it '新規作成フォームへリダイレクトされること' do
          expect(response).to redirect_to new_admin_user_path
        end

        it 'エラーメッセージが表示されること' do
          follow_redirect!
          expect(inertia.props[:errors]).to include(name: ['名前を入力してください'])
        end
      end

      context 'メールアドレスが重複している場合' do
        it 'ユーザーが作成されないこと' do
          expect { post('/admin/users', params: duplicate_email_params) }.not_to change(User, :count)
        end
      end
    end
  end

  describe 'PATCH /admin/users/:id' do
    let(:valid_update_params) do
      {
        user: {
          name: 'ユーザーBB',
          email: 'test22@example.com'
        }
      }
    end

    let(:invalid_update_params) do
      {
        user: {
          name: 'ユーザーBB',
          email: ''
        }
      }
    end

    context '正常なパラメータの場合' do
      before { patch("/admin/users/#{user.id}", params: valid_update_params) }

      it 'foundがかえってくること' do
        expect(response).to have_http_status :found
      end

      it 'ユーザーが更新され、nameが正しいこと' do
        expect(User.last.name).to eq 'ユーザーBB'
      end

      it 'ユーザーが更新され、emailが正しいこと' do
        expect(User.last.email).to eq 'test22@example.com'
      end

      it '詳細ページにリダイレクトすること' do
        expect(response).to redirect_to(admin_user_path(user))
      end

      it '正しいフラッシュメッセージが表示されること' do
        expect(flash[:notice]).to eq 'ユーザー「ユーザーBB」を更新しました'
      end
    end

    context '不正なパラメータの場合' do
      before { patch("/admin/users/#{user.id}", params: invalid_update_params) }

      it '編集フォームへリダイレクトされること' do
        expect(response).to redirect_to edit_admin_user_path(user)
      end

      it 'ユーザーが更新されないこと' do
        expect(User.last.email).to eq 'test2@example.com'
      end

      it 'エラーメッセージが表示されること' do
        follow_redirect!
        expect_inertia.to render_component 'Admin/Users/Edit'
        expect(inertia.props[:errors]).to include(email: ['メールアドレスを入力してください'])
      end
    end
  end

  describe 'NUL文字を含む値' do
    it '更新では400を返し、どの項目も変えないこと' do
      %i[name email password].each do |attribute|
        expect { patch "/admin/users/#{user.id}", params: { user: { attribute => "nul\0value" } } }.not_to(change { user.reload.attributes })
        expect(response).to have_http_status(:bad_request)
      end
    end

    it '登録では400を返し、ユーザーを増やさないこと' do
      params = { user: { name: '新規', email: 'nul@example.com', password: "pass\0word" } }
      expect { post '/admin/users', params: params }.not_to change(User, :count)
      expect(response).to have_http_status(:bad_request)
    end
  end

  describe '管理者権限の付け外し' do
    it '新規作成で管理者権限を付けられること' do
      post('/admin/users', params: { user: { name: '管理者C', email: 'admin3@example.com', admin: '1', password: 'password', password_confirmation: 'password' } })
      expect(User.find_by!(email: 'admin3@example.com')).to be_admin
    end

    it '新規作成で管理者権限を指定しなければ一般ユーザーになること' do
      post('/admin/users', params: { user: { name: '一般C', email: 'user3@example.com', password: 'password', password_confirmation: 'password' } })
      expect(User.find_by!(email: 'user3@example.com')).not_to be_admin
    end

    it 'ほかのユーザーに管理者権限を付けられること' do
      patch("/admin/users/#{user.id}", params: { user: { admin: '1' } })
      expect(user.reload).to be_admin
    end

    it 'ほかのユーザーの管理者権限を外せること' do
      other_admin = create(:user, admin: true, email: 'admin4@example.com')
      patch("/admin/users/#{other_admin.id}", params: { user: { admin: '0' } })
      expect(other_admin.reload).not_to be_admin
    end

    context '自分自身の管理者権限を外そうとした場合' do
      before { patch("/admin/users/#{admin_user.id}", params: { user: { name: '管理者AA', admin: '0' } }) }

      it '管理者権限は外れないこと' do
        expect(admin_user.reload).to be_admin
      end

      it 'ほかの項目は更新されること' do
        expect(admin_user.reload.name).to eq '管理者AA'
      end
    end

    context '管理者権限に空文字を送った場合' do
      before { patch("/admin/users/#{user.id}", params: { user: { admin: '' } }) }

      it '500 にならず編集フォームへリダイレクトされること' do
        expect(response).to redirect_to edit_admin_user_path(user)
      end

      it '管理者権限は変わらないこと' do
        expect(user.reload).not_to be_admin
      end
    end
  end

  describe 'DELETE /admin/users/:id' do
    context '他のユーザーを削除する場合' do
      before { delete "/admin/users/#{user.id}" }

      it 'foundがかえってくること' do
        expect(response).to have_http_status :found
      end

      it 'ユーザーが削除されること' do
        expect(User.last.email).to eq 'test@example.com'
      end

      it '正しいフラッシュメッセージが表示されること' do
        expect(flash[:notice]).to eq "ユーザー「#{user.name}」を削除しました"
      end
    end

    context '自分自身を削除しようとする場合' do
      before { delete "/admin/users/#{admin_user.id}" }

      it 'ユーザー一覧にリダイレクトされること' do
        expect(response).to redirect_to(admin_users_url)
      end

      it '適切なフラッシュメッセージが表示されること' do
        expect(flash[:notice]).to eq(I18n.t('cannot_delete_yourself'))
      end

      it 'ユーザーが削除されないこと' do
        expect(User.find_by(id: admin_user.id)).to be_present
      end
    end
  end
end
