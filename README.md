# README

## 2025/03/27

古い内容ですが、github actionsの利用量カウントから除外させたいので一旦publicにします。

## 概要

<https://taskleaf-spc0.onrender.com/>

[現場で使える Ruby on Rails 5速習実践ガイド](https://book.mynavi.jp/ec/products/detail/id=93905)の成果物をどんどんアップデートしていく学習用リポジトリ。
タスク管理サイト。

## Stack

[![codecov](https://codecov.io/gh/kakikubo/taskleaf/graph/badge.svg?token=JXU7YSO6G1)](https://codecov.io/gh/kakikubo/taskleaf)
[![Ruby](https://img.shields.io/badge/ruby-4.1.0-blue.svg)](https://www.ruby-lang.org/)
[![Rails](https://img.shields.io/badge/rails-8.1.0-blue.svg)](https://rubyonrails.org/)
[![Turso](https://img.shields.io/badge/turso-libSQL-blue.svg)](https://turso.tech)

## Environments

- PaaS <https://render.com>
- DaaS <https://turso.tech>

PaaSとして<render.com>を、さらにDaaSとして<turso.tech>（libSQL）を使っている。開発とテストは SQLite のファイル（`storage/*.sqlite3`）を使う。
mainにマージする事でデプロイが走るようになっている。

### 本番の DB

Render の環境変数に以下を設定する。`DATABASE_URL` が残っていると `config/database.yml` より優先されるので消しておく。

| 変数 | 値 |
|---|---|
| `TURSO_DATABASE_URL` | `libsql://<DB名>-<組織名>.<リージョン>.turso.io` |
| `TURSO_AUTH_TOKEN` | `turso db tokens create <DB名>` で発行したトークン |

スキーマはデプロイ時に `bin/render-build.sh` の `db:prepare` が作る。空の DB にはユーザーがいないので、最初の管理者は手元から本番の DB につないで作る。

```bash
SECRET_KEY_BASE_DUMMY=1 RAILS_ENV=production TURSO_DATABASE_URL=... TURSO_AUTH_TOKEN=... ADMIN_EMAIL=... ADMIN_PASSWORD=... \
  bin/rails runner 'User.create!(name: "admin", email: ENV.fetch("ADMIN_EMAIL"), password: ENV.fetch("ADMIN_PASSWORD"), admin: true)'
```

接続は `lib/turso` のアダプタが行う。Rails 標準の sqlite3 アダプタを継承し、SQL の実行だけを Turso の HTTP API に置き換えている。確認用の spec は libSQL のサーバーを起動して動かす。

```bash
docker compose --profile turso up -d libsql
TURSO_TEST_URL=http://127.0.0.1:18080 bundle exec rspec spec/lib/turso
```

### 本番のメール送信

タスクを作ると、作成した本人に通知メールを送る。送信には SMTP のサービスを使い、Render の環境変数に以下を設定する。

| 変数 | 値 |
|---|---|
| `SMTP_ADDRESS` | SMTP サーバーのホスト名（Brevo なら `smtp-relay.brevo.com`） |
| `SMTP_USER_NAME` | SMTP のログイン名 |
| `SMTP_PASSWORD` | SMTP のパスワード（Brevo なら API キーではなく SMTP キー） |
| `MAIL_FROM` | 送信元アドレス。送信サービスで認証済みのものを使う |
| `SMTP_PORT` | 省略可。既定は `2525` |

- Render の無料プランは 25 / 465 / 587 番ポートへの送信を[止めている](https://render.com/articles/can-i-send-email-over-smtp-from-render)ため、それ以外のポートを使う。
- 接続は STARTTLS を必須にしている（465 / 2465 番のような最初から TLS でつなぐポートには対応しない）。
- `SMTP_PORT` 以外のどれかが未設定のあいだはメールを送らず、起動時のログに足りない変数名を出す。

## ローカル開発環境の整備

Dockerを使わない場合は以下の通り。DB は SQLite なので、起動しておくサービスや環境変数は不要

初回は`bin/setup`を叩く

```bash
bin/setup
```

起動してみる

```bash
bundle exec rails s
```

## API の認証

`/api/v1` は `Authorization: Bearer <token>` ヘッダーで認証します（画面のログインセッションでは使えません）。トークンの有効期間は 24 時間で、パスワードを変更すると無効になります。

```bash
# トークンの発行
curl -X POST http://localhost:3000/api/v1/session -d 'session[email]=admin@example.com' -d 'session[password]=password'
# タスクの参照
curl -H "Authorization: Bearer <token>" http://localhost:3000/api/v1/tasks/1
```

## その他

erbではなくslimを使う為にhtml2slimを使用。デフォルトのerbファイルは以下のコマンドで変換済み

```bash
bundle exec erb2slim app/views/layouts/ --delete
```

## rspecのインストール

```bash
bundle
bin/rails g rspec:install
```

テストを実行するサンプル

```bash
bundle exec rspec --dry-run spec/system/tasks_spec.rb -f d
```

## sandboxモード

`-s`をつけるとsandboxモードで起動出来る。DBの変更はすべてロールバックされる

```bash
kakikubo@kair ~/Documents/learning-rails/taskleaf % bin/rails c -s
Running via Spring preloader in process 2985
Loading development environment in sandbox (Rails 5.2.3)
Any modifications you make will be rolled back on exit
irb(main):001:0> user = User.first
  User Load (0.5ms)  SELECT  "users".* FROM "users" ORDER BY "users"."id" ASC LIMIT $1  [["LIMIT", 1]]
=> #<User id: 1, name: "匿名", email: "user@examle.com", password_digest: "digest", created_at: "2019-06-09 11:17:56", updated_at: "2019-06-09 11:17:56", admin: false>
irb(main):002:0> task = user.tasks.new(name:'')
=> #<Task id: nil, name: "", description: nil, created_at: nil, updated_at: nil, user_id: 1>
irb(main):003:0> task.valid?
=> true
irb(main):004:0> #ここでCtrl-Dを押してexitする
   (0.5ms)  ROLLBACK
kakikubo@kair ~/Documents/learning-rails/taskleaf %
```

## mail送信テスト

mailcatcher用のコンテナを起動しているので、

<http://lvh.me:50080>

で参照できます。

※ [参考リンク](https://qiita.com/pocari/items/de0436c39ffc65647cf0)

## kaminari

paginationでkaminariを使用している。スタイルを適用するために以下を実行してます。

```bash
bin/rails g kaminari:views bootstrap4
```

## guard-rspec

```bash
make guard
```

したあとでテストファイルを編集していると自動でテスト実行を再開してくれる
