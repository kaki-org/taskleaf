# frozen_string_literal: true

module Admin
  class UsersController < ApplicationController
    before_action :require_admin

    def index
      @users = User.order(:id).page(page_param)
      render inertia: 'Admin/Users/Index', props: {
        users: @users.map { |user| user_props(user) },
        pagination: { current_page: @users.current_page, total_pages: @users.total_pages }
      }
    end

    def show
      @user = User.find(params.expect(:id))
      render inertia: 'Admin/Users/Show', props: { user: user_props(@user) }
    end

    def new
      @user = User.new
      render inertia: 'Admin/Users/New'
    end

    def edit
      @user = User.find(params.expect(:id))
      render inertia: 'Admin/Users/Edit', props: { user: @user.slice(:id, :name, :email, :admin) }
    end

    def create
      @user = User.new(user_params)

      if @user.save
        redirect_to admin_user_url(@user), notice: "ユーザー「#{@user.name}」を登録しました"
      else
        redirect_to new_admin_user_url, inertia: { errors: @user.errors.to_hash(true) }
      end
    end

    def update
      @user = User.find(params.expect(:id))

      # ログイン中の管理者が自分の管理者権限を外すと、管理画面に戻れなくなるため変更させない
      # 管理者 2 人が互いの権限を同時に外すと 0 人になりうるが、ロックを取るほどの頻度ではないので許容する
      attributes = @user == current_user ? user_params.except(:admin) : user_params
      if @user.update(attributes)
        # 自分のパスワードを変えた本人は、ログインし直さずに使い続けられるようにする
        store_user_in_session(@user) if @user == current_user
        redirect_to admin_user_url(@user), notice: "ユーザー「#{@user.name}」を更新しました"
      else
        redirect_to edit_admin_user_url(@user), inertia: { errors: @user.errors.to_hash(true) }
      end
    end

    def confirm_destroy
      return if user_own_request?

      @user = User.find(params.expect(:user_id))
      render inertia: 'Admin/Users/ConfirmDestroy', props: { user: user_props(@user) }
    end

    def destroy
      return if user_own_request?

      @user = User.find(params.expect(:id))
      @user.destroy
      redirect_to admin_users_url, notice: "ユーザー「#{@user.name}」を削除しました"
    end

    private

    def user_own_request?
      user_id = params[:id] || params[:user_id]
      if current_user.id == user_id.to_i
        redirect_to admin_users_url, notice: I18n.t('cannot_delete_yourself')
        return true
      end
      false
    end

    def user_params
      # 管理者権限の付け外しは require_admin で管理者に限っているため、admin も受け付ける
      params.expect(user: %i[name email admin password password_confirmation])
    end

    def user_props(user)
      user.slice(:id, :name, :email, :admin).merge(created_at: display_time(user.created_at), updated_at: display_time(user.updated_at))
    end

    def require_admin
      redirect_to root_url unless current_user.admin?
    end
  end
end
