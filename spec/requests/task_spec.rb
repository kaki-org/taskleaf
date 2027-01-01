# frozen_string_literal: true

require 'rails_helper'

describe Task do
  context 'ログインしている場合' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'test@example.com', password: 'password') }

    context '通常のタスク一覧の場合' do
      before do
        create(:user, email: 'test2@example.com', password: 'password')
        create(:task, name: '最初のタスク', user:)
        create(:task, name: '次のタスク', user:)
        create(:task, name: '最後のタスク', user:)
        get '/tasks'
      end

      it 'okがかえってくること' do
        expect(response).to have_http_status :ok
      end

      it 'タスク一覧が表示されること' do
        expect_inertia.to render_component 'Tasks/Index'
        expect(inertia.props[:tasks].pluck(:name)).to include('最初のタスク', '次のタスク', '最後のタスク')
      end

      it 'ページ情報を渡すこと' do
        expect_inertia.to have_props(pagination: { current_page: 1, total_pages: 1 })
      end

      it '件数表示を HTML を含まない文字列で渡すこと' do
        expect(inertia.props[:entries_info]).to match(/\A\d+件のtasksが表示されています\z/)
      end

      it '通常は画面上にバースデーメッセージが出力されない' do
        expect_inertia.to have_props(special_time: false)
      end
    end

    context '特別な日の判定をする場合' do
      before do
        travel_to(Time.zone.parse('2020-03-13')) do
          get '/tasks'
        end
      end

      it '誕生日には画面上にバースデーメッセージが出力される' do
        expect_inertia.to have_props(special_time: true)
      end
    end

    context '記念日の年が異なる場合' do
      before do
        travel_to(Time.zone.parse('2026-03-13')) do
          get '/tasks'
        end
      end

      it '年が異なっても月日が同じならバースデーメッセージが出力される' do
        expect_inertia.to have_props(special_time: true)
      end
    end

    # 日本時間の 3/13 は、UTC では 3/12 15:00 から 3/13 15:00 まで
    context '日付の境目の場合' do
      {
        '2026-03-12T14:59:59Z' => false,
        '2026-03-12T15:00:00Z' => true,
        '2026-03-13T14:59:59Z' => true,
        '2026-03-13T15:00:00Z' => false
      }.each do |now, expected|
        it "#{now} のバースデーメッセージの有無を日本時間で判定する（#{expected}）" do
          travel_to(Time.iso8601(now)) { get '/tasks' }
          expect_inertia.to have_props(special_time: expected)
        end
      end
    end

    context '登録日時が UTC と日本時間で別の日になる場合' do
      let!(:task) { create(:task, name: '日本時間で30日', user:, created_at: '2026-12-29T15:00:00Z', updated_at: '2026-12-30T13:07:30Z') }

      before { create(:task, name: '日本時間で29日', user:, created_at: '2026-12-29T14:59:59Z') }

      it '一覧の登録日時を日本時間で渡すこと' do
        get '/tasks'
        expect(inertia.props[:tasks].pluck(:name, :created_at)).to include(
          ['日本時間で30日', '2026/12/30 00:00'], ['日本時間で29日', '2026/12/29 23:59']
        )
      end

      it '詳細の登録日時と更新日時を日本時間で渡すこと' do
        get task_path(task)
        expect(inertia.props[:task]).to include(created_at: '2026/12/30 00:00', updated_at: '2026/12/30 22:07')
      end

      it '登録日時の検索で、日付を日本時間の 0 時として扱うこと' do
        get '/tasks', params: { q: { created_at_gteq: '2026-12-30' } }
        names = inertia.props[:tasks].pluck(:name)
        expect(names).to include('日本時間で30日')
        expect(names).not_to include('日本時間で29日')
      end

      it 'CSV の日時を日本時間で出力すること' do
        get '/tasks.csv'
        row = CSV.parse(response.body, headers: true).find { |r| r['name'] == '日本時間で30日' }
        expect(row.to_h).to include('created_at' => '2026-12-30 00:00:00 +0900', 'updated_at' => '2026-12-30 22:07:30 +0900')
      end
    end

    context '記念日でない日の場合' do
      before do
        travel_to(Time.zone.parse('2026-04-01')) do
          get '/tasks'
        end
      end

      it 'バースデーメッセージが出力されない' do
        expect_inertia.to have_props(special_time: false)
      end
    end
  end

  context 'ログインしていない場合' do
    before { get '/tasks' }

    it 'foundが返ってくること' do
      expect(response).to have_http_status :found
    end

    it 'ログイン画面に遷移する事' do
      expect(response).to require_login
    end
  end

  context '他人でログインしている場合' do
    include_context 'other_userでログイン済みの時'

    let(:other_user) { create(:user, admin: true, email: 'other@example.com', password: 'password') }
    let(:user) { create(:user, admin: true, email: 'test@example.com', password: 'password') }

    before do
      create(:task, name: '他人のタスク', user: other_user)
      create(:task, name: '最初のタスク', user:)
      create(:task, name: '次のタスク', user:)
      create(:task, name: '最後のタスク', user:)

      get '/tasks'
    end

    it 'okレスポンスがかえってくること' do
      expect(response).to have_http_status :ok
    end

    it '他人のタスクの一覧のみ取得できる事' do
      expect(inertia.props[:tasks].pluck(:name)).to include '他人のタスク'
    end

    it '自分のタスクの一覧は取得できない事' do
      expect(inertia.props[:tasks].pluck(:name)).not_to include('最初のタスク', '次のタスク', '最後のタスク')
    end
  end

  describe '新規作成画面' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }

    before { get '/tasks/new' }

    it 'okレスポンスがかえってくること' do
      expect(response).to have_http_status :ok
    end

    it '新規作成画面が表示される事' do
      expect_inertia.to render_component 'Tasks/New'
    end
  end

  describe '新規作成機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:task_params) { attributes_for(:task) }

    context '正しいパラメータを送信するとき' do
      before do
        perform_enqueued_jobs { post tasks_path, params: { task: task_params } }
      end

      it 'foundレスポンスがかえってきていること' do
        expect(response).to have_http_status :found
      end

      it 'タスクを作成できる事' do
        expect(described_class.last.name).to eq task_params[:name]
      end

      it 'メールが送信される事' do
        sender = ActionMailer::Base.deliveries.last.from
        expect(last_email).to be_delivered_from sender
      end

      it 'メールの宛先が正しいこと' do
        expect(last_email).to be_delivered_to 'admin@example.com'
      end

      it 'メールの送信元が正しいこと' do
        expect(last_email).to be_delivered_from 'taskleaf@example.com'
      end

      it 'メールの件名が正しいこと' do
        expect(last_email).to have_subject 'タスク作成完了メール'
      end

      it 'メールの本文が正しいこと' do
        expect(last_email).to have_body_text '以下のタスクを作成しました'
      end
    end

    context 'メールを送信するとき' do
      it 'リクエスト内では送信せずジョブに積む事' do
        expect do
          post tasks_path, params: { task: task_params }
        end.to have_enqueued_mail(TaskMailer, :creation_email)
        expect(response).to have_http_status :found
      end
    end

    context '不正なパラメータを送信するとき' do
      let(:task_params) { attributes_for(:task, name: '') }

      before do
        post tasks_path, params: { task: task_params }
      end

      it 'タスクの作成に失敗し新規作成画面へリダイレクトされる事' do
        expect(response).to redirect_to new_task_path
      end

      it 'エラーメッセージが表示される事' do
        follow_redirect!
        expect_inertia.to have_props(errors: { name: ['名称を入力してください'] })
      end
    end
  end

  describe '詳細表示機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:task) { create(:task, user:) }

    before { get task_path(task.id) }

    it 'okレスポンスがかえってくること' do
      expect(response).to have_http_status :ok
    end

    it 'タスクの詳細が表示される事' do
      expect_inertia.to render_component 'Tasks/Show'
      expect(inertia.props[:task]).to include(id: task.id, name: task.name)
    end

    # 詳細画面は description_html を dangerouslySetInnerHTML で描画するため、サーバ側のエスケープが XSS 対策のすべてになる
    context '説明文に HTML・改行・URL が含まれる場合' do
      let(:task) { create(:task, user:, description: "<script>alert(1)</script>\n<b>太字</b>\nhttps://example.com/page") }
      let(:description_html) { inertia.props[:task][:description_html] }

      it 'HTML タグをエスケープすること' do
        expect(description_html).not_to include('<script>', '<b>')
        expect(description_html).to include('&lt;script&gt;alert(1)&lt;/script&gt;', '&lt;b&gt;太字&lt;/b&gt;')
      end

      it '改行を <br> にし、div で囲むこと' do
        expect(description_html).to start_with('<div>').and end_with('</div>')
        # Rails のバージョンによって <br> と <br /> のどちらも出るので、両方を数える
        expect(description_html.scan(%r{<br\s*/?>}).size).to eq 2
      end

      it 'URL をリンクにすること' do
        expect(description_html).to include('<a href="https://example.com/page">https://example.com/page</a>')
      end
    end

    context '説明文の URL に HTML が仕込まれている場合' do
      let(:task) { create(:task, user:, description: 'https://example.com/"><script>alert(1)</script>') }

      # どこまでを URL とみなすかは gem の実装で変わりうるので、出力全体ではなく守りたい性質だけを確かめる
      it 'リンクの属性から抜け出せず、残りは文字列として扱うこと' do
        fragment = Nokogiri::HTML5.fragment(inertia.props[:task][:description_html])
        expect(fragment.css('*').map(&:name)).to eq %w[div a]
        expect(fragment.at_css('a').attributes.keys).to eq %w[href]
        expect(fragment.text).to eq task.description
      end
    end

    context '説明文に javascript: の URL が含まれる場合' do
      let(:task) { create(:task, user:, description: 'javascript:alert(1)') }

      it 'リンクにしないこと' do
        expect(inertia.props[:task][:description_html]).to eq '<div>javascript:alert(1)</div>'
      end
    end

    context '説明文の URL のホストにドットがない場合' do
      let(:task) { create(:task, user:, description: 'http://localhost:3000/tasks') }

      it 'リンクにすること' do
        expect(inertia.props[:task][:description_html]).to include('<a href="http://localhost:3000/tasks">http://localhost:3000/tasks</a>')
      end
    end

    context '説明文が空の場合' do
      let(:task) { create(:task, user:, description: nil) }

      it '空の div を渡すこと' do
        expect(inertia.props[:task][:description_html]).to eq '<div></div>'
      end
    end
  end

  describe '編集画面表示' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:task) { create(:task, user: user) }

    before { get edit_task_path(task) }

    it 'okレスポンスがかえってくること' do
      expect(response).to have_http_status :ok
    end

    it '編集画面が表示されること' do
      expect_inertia.to render_component 'Tasks/Edit'
    end

    it 'タスク名が表示されていること' do
      expect_inertia.to have_props(task: { id: task.id, name: task.name, description: task.description })
    end
  end

  describe '編集機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:task) { create(:task, user:) }
    let(:new_task_name) { '新しいタスク名' }

    before do
      patch task_path(task.id), params: { task: { name: new_task_name } }
    end

    it 'foundのレスポンスがかえってくること' do
      expect(response).to have_http_status :found
    end

    it 'タスクの編集ができる事' do
      expect(described_class.last.name).to eq new_task_name
    end
  end

  describe '編集機能で失敗' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:task) { create(:task, user:) }
    let(:new_task_name) { '' }

    before do
      patch task_path(task.id), params: { task: { name: new_task_name } }
    end

    it '編集画面へリダイレクトされること' do
      expect(response).to redirect_to edit_task_path(task)
    end

    it 'エラーメッセージが表示される事' do
      follow_redirect!
      expect_inertia.to have_props(errors: { name: ['名称を入力してください'] })
    end
  end

  describe '検索機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:other_user) { create(:user, admin: true) }

    context 'タイトルで検索する場合' do
      before do
        create(:task, name: '最初のタスク', user:)
        create(:task, name: '次のタスク', user:)
        create(:task, name: '最後のタスク', user:)
        create(:task, name: 'ユーザ2の最初のタスク', user: other_user)
        get '/tasks', params: { q: { name_cont: '最初のタスク' } }
      end

      it '検索キーワードに一致する自分のタスクだけが表示されること' do
        expect(inertia.props[:tasks].pluck(:name)).to eq ['最初のタスク']
      end

      it '検索条件を画面に返すこと' do
        expect_inertia.to have_props(query: { name_cont: '最初のタスク' })
      end
    end

    context 'q がハッシュでない場合' do
      before do
        create(:task, name: '最初のタスク', user:)
        get '/tasks', params: { q: 'foo' }
      end

      it '検索条件なしで自分のタスクを全件表示すること' do
        expect(response).to have_http_status(:ok)
        expect(inertia.props[:tasks].size).to eq user.tasks.count
        expect(inertia.props[:tasks].pluck(:name)).to include '最初のタスク'
        expect_inertia.to have_props(query: {})
      end
    end
  end

  describe '削除確認画面' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let!(:task) { create(:task, user:) }

    before do
      get "/tasks/#{task.id}/confirm_destroy"
    end

    it 'タスク削除のレスポンスが200であること' do
      expect(response).to have_http_status :ok
    end

    it 'タスクの削除確認画面が表示される事' do
      expect_inertia.to render_component 'Tasks/ConfirmDestroy'
    end

    it 'タスクの詳細が表示される事' do
      expect(inertia.props[:task]).to include(id: task.id, name: task.name)
    end
  end

  describe '削除機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let!(:task) { create(:task, user:) }

    before do
      delete "/tasks/#{task.id}"
    end

    it 'レスポンスがfoundであること' do
      expect(response).to have_http_status :found
    end

    it 'タスクが削除されること' do
      expect(described_class.find_by(id: task.id)).to be_nil
    end

    it 'タスク一覧画面にリダイレクトされること' do
      expect(response).to redirect_to tasks_path
      # expect(response.body).to include "「#{task.name}」を削除しました"
    end
  end

  describe '他ユーザーのタスクへのアクセス制限' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:other_user) { create(:user, admin: false, email: 'other@example.com', password: 'password') }
    let!(:other_task) { create(:task, user: other_user) }

    context '他ユーザーのタスク詳細ページにアクセスする場合' do
      it 'ステータスコードが404であること' do
        get task_path(other_task)
        expect(response).to have_http_status :not_found
      end
    end

    context '他ユーザーのタスク編集ページにアクセスする場合' do
      it 'ステータスコードが404であること' do
        get edit_task_path(other_task)
        expect(response).to have_http_status :not_found
      end
    end

    context '他ユーザーのタスクを更新しようとする場合' do
      it 'ステータスコードが404であること' do
        patch task_path(other_task), params: { task: { name: '更新テスト' } }
        expect(response).to have_http_status :not_found
      end
    end

    context '他ユーザーのタスクを削除しようとする場合' do
      it 'ステータスコードが404であること' do
        delete task_path(other_task)
        expect(response).to have_http_status :not_found
      end
    end
  end

  describe '不正な値を送るタスク登録' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, email: 'invalid@example.com', password: 'password') }

    it 'NUL文字を含むと400を返し、タスクを増やさないこと' do
      expect { post tasks_path, params: { task: { name: "a\0b" } } }.not_to change(described_class, :count)
      expect(response).to have_http_status :bad_request
    end

    it '配列の中にNUL文字を含むと400を返すこと' do
      get tasks_path, params: { q: { name_in: ['a', "a\0b"] } }
      expect(response).to have_http_status :bad_request
    end

    it 'ファイル名にNUL文字を含むと400を返し、タスクを増やさないこと' do
      image = Rack::Test::UploadedFile.new(StringIO.new('image'), 'image/png', original_filename: "a\0b.png")
      expect { post tasks_path, params: { task: { name: '画像', image: } } }.not_to change(described_class, :count)
      expect(response).to have_http_status :bad_request
    end

    it 'imageに不正な文字列を送ると400を返し、タスクを増やさないこと' do
      expect { post tasks_path, params: { task: { name: '画像', image: 'invalid' } } }.not_to change(described_class, :count)
      expect(response).to have_http_status :bad_request
    end
  end

  describe '一覧の並び順' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, email: 'sort@example.com', password: 'password') }

    def listed_ids(params = {})
      get tasks_path, params: params
      inertia.props[:tasks].pluck(:id)
    end

    context '作成日時の異なるタスクがある場合' do
      let!(:newest) { create(:task, user:, name: 'B', created_at: 1.day.from_now) }
      let!(:oldest) { create(:task, user:, name: 'C', created_at: 1.year.ago) }

      it '並び替えの指定がなければ新しいタスクが先頭、古いタスクが末尾に出ること' do
        ids = listed_ids
        expect(ids.first).to eq newest.id
        expect(ids.last).to eq oldest.id
      end

      it '並び替えの指定があればそちらを優先すること' do
        expect(listed_ids(q: { s: 'created_at asc' }).first).to eq oldest.id
      end

      it '並び替えに使えない項目を指定されたら既定の並び順にすること' do
        expect(listed_ids(q: { s: 'user_id asc' }).first).to eq newest.id
      end
    end

    context '名称も作成日時も同じタスクが複数ページにわたる場合' do
      before do
        user.tasks.destroy_all
        create_list(:task, Kaminari.config.default_per_page + 5, user:, name: '同名', created_at: Time.zone.local(2026, 1, 1))
      end

      [nil, 'name asc', 'name desc', 'created_at asc', 'created_at desc'].each do |sort|
        it "#{sort || '指定なし'}の並び順で、全ページを通して id の大きい順に重複も抜けもなく出ること" do
          ids = [1, 2].flat_map { |page| listed_ids({ page:, q: { s: sort }.compact }) }
          expect(ids).to eq described_class.where(user:).ids.sort.reverse
        end
      end
    end
  end

  describe '一覧のページ番号' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, email: 'pager@example.com', password: 'password') }

    it '桁あふれするページ番号を送っても500にならないこと' do
      get tasks_path, params: { page: '9' * 20 }
      expect(response).to have_http_status :ok
    end
  end

  describe 'CSV出力機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }

    before do
      create(:task, name: 'CSVテスト用タスク', user: user)
      get tasks_path(format: :csv)
    end

    it 'ステータスコードが200であること' do
      expect(response).to have_http_status :ok
    end

    it 'Content-Typeがtext/csvであること' do
      expect(response.headers['Content-Type']).to include 'text/csv'
    end

    it 'CSVデータにタスク名が含まれていること' do
      expect(response.body).to include 'CSVテスト用タスク'
    end

    context 'タスクが1ページの件数を超える場合' do
      before { create_list(:task, Kaminari.config.default_per_page, user: user) }

      it '全件が出力されること' do
        get tasks_path(format: :csv)
        expect(CSV.parse(response.body, headers: true).size).to eq user.tasks.count
      end

      it 'ページ番号を指定しても全件が出力されること' do
        get tasks_path(format: :csv, page: 2)
        expect(CSV.parse(response.body, headers: true).size).to eq user.tasks.count
      end
    end
  end

  describe 'CSVインポート機能' do
    include_context 'userでログイン済みの時'

    let(:user) { create(:user, admin: true, email: 'admin@example.com', password: 'password') }
    let(:file) { fixture_file_upload('spec/fixtures/files/tasks.csv', 'text/csv') }

    def csv_upload(content)
      Rack::Test::UploadedFile.new(StringIO.new(content), 'text/csv', original_filename: 'tasks.csv')
    end

    context '正しいCSVファイルをアップロードする場合' do
      it 'タスクが増加すること' do
        expect do
          post import_tasks_path, params: { file: file }
        end.to change(described_class, :count)
      end

      it 'タスク一覧画面にリダイレクトされること' do
        post import_tasks_path, params: { file: file }
        expect(response).to redirect_to tasks_path
      end

      it '正しいフラッシュメッセージが表示されること' do
        post import_tasks_path, params: { file: file }
        expect(flash[:notice]).to eq I18n.t('task_created')
      end
    end

    context '不正な行を含むCSVファイルをアップロードする場合' do
      let(:invalid_file) { fixture_file_upload('spec/fixtures/files/tasks_invalid.csv', 'text/csv') }

      it 'タスクが増加しないこと（全件ロールバック）' do
        expect do
          post import_tasks_path, params: { file: invalid_file }
        end.not_to change(described_class, :count)
      end

      it 'タスク一覧画面にリダイレクトされること' do
        post import_tasks_path, params: { file: invalid_file }
        expect(response).to redirect_to tasks_path
      end

      it 'エラー内容を含むフラッシュメッセージが表示されること' do
        post import_tasks_path, params: { file: invalid_file }
        expect(flash[:alert]).to include 'インポートに失敗しました'
      end
    end

    context '壊れたCSVファイルをアップロードする場合' do
      let(:malformed_file) { fixture_file_upload('spec/fixtures/files/tasks_malformed.csv', 'text/csv') }

      it 'タスクを増やさずエラーが表示されること' do
        expect do
          post import_tasks_path, params: { file: malformed_file }
        end.not_to change(described_class, :count)
        expect(response).to redirect_to tasks_path
        expect(flash[:alert]).to include 'CSVファイルの形式が正しくありません'
      end
    end

    context 'CSVではないファイルをアップロードする場合' do
      let(:image_file) { fixture_file_upload('spec/factories/redkaki.png', 'image/png') }

      it 'タスクを増やさずエラーが表示されること' do
        expect do
          post import_tasks_path, params: { file: image_file }
        end.not_to change(described_class, :count)
        expect(response).to redirect_to tasks_path
        expect(flash[:alert]).to include 'CSVファイルの形式が正しくありません'
      end
    end

    context '見出し行のないCSVで大量の行がエラーになる場合' do
      let(:headerless_file) { csv_upload((1..200).map { |i| "task#{i},desc" }.join("\n")) }

      it 'Cookieの上限を超えず、エラーを件数を絞って表示すること' do
        expect do
          post import_tasks_path, params: { file: headerless_file }
        end.not_to change(described_class, :count)
        expect(response).to redirect_to tasks_path
        expect(flash[:alert]).to include('2行目', 'ほか194件')
      end
    end

    context 'NUL文字を含むCSVをアップロードする場合' do
      it 'タスクを増やさずエラーが表示されること' do
        expect do
          post import_tasks_path, params: { file: csv_upload("name,description\nab\0c,desc\n") }
        end.not_to change(described_class, :count)
        expect(response).to redirect_to tasks_path
        expect(flash[:alert]).to include '使用できない文字が含まれています'
      end
    end

    context 'ファイルを選択せずにインポートする場合' do
      it 'タスクが増加しないこと' do
        expect do
          post import_tasks_path
        end.not_to change(described_class, :count)
      end

      it 'タスク一覧画面にリダイレクトされること' do
        post import_tasks_path
        expect(response).to redirect_to tasks_path
      end

      it '成功ではなくエラーが表示されること' do
        post import_tasks_path
        expect(flash[:notice]).not_to eq I18n.t('task_created')
        expect(flash[:alert]).to include 'ファイルを選択してください'
      end
    end
  end
end
