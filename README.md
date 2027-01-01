# README

## 2025/03/27

古い内容ですが、github actionsの利用量カウントから除外させたいので一旦publicにします。

## 概要

<https://taskleaf-spc0.onrender.com/>

[現場で使える Ruby on Rails 5速習実践ガイド](https://book.mynavi.jp/ec/products/detail/id=93905)の成果物をどんどんアップデートしていく学習用リポジトリ。
タスク管理サイト。

## Stack

[![codecov](https://codecov.io/gh/kakikubo/taskleaf/graph/badge.svg?token=JXU7YSO6G1)](https://codecov.io/gh/kakikubo/taskleaf)

- Ruby on Rails
- Inertia + React (TypeScript)、Bootstrap 5。ビルドは Vite、パッケージ管理は Bun
- SQLite（本番は Turso）

バージョンは `.tool-versions`、`Gemfile.lock`、`package.json` を参照。構成の詳細は [CLAUDE.md](CLAUDE.md) にある。

## Environments

- PaaS <https://render.com>
- DaaS <https://turso.tech>

PaaSとして<render.com>を、さらにDaaSとして<turso.tech>（libSQL）を使っている。開発とテストは SQLite のファイル（`storage/*.sqlite3`）を使う。
mainにマージする事でデプロイが走るようになっている。
ヘルスチェック用に `/up` を用意している（起動していれば 200 を返す。DB には接続しない）。Render の Health Check Path に設定する。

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

## ローカル開発環境の整備

### Docker を使わない場合

Ruby・Node.js・Bun を使う。バージョンは `.tool-versions` が正。DB は SQLite のファイルなので、起動しておくサービスや環境変数は不要。

初回は以下を実行する。`bin/setup` は gem のインストール、DB の作成、シードの投入まで行う。

```bash
bun install
bin/setup --skip-server
```

Rails と Vite の dev server を一緒に起動する。

```bash
bundle exec foreman start -f Procfile.dev
```

<http://localhost:3000> を開き、シードのユーザー（`admin@example.com` / `password`）でログインする。

`bin/rails server` だけでも動く。その場合は HMR が効かず、画面のソースを変更すると次のリクエストのときに Vite がビルドする。

### Docker を使う場合

```bash
make init # 初回のみ。イメージのビルド、パッケージのインストール、DB の作成
make up
```

<http://localhost:13000> を開く。Vite の dev server は使わず、リクエストのときにビルドする。

`package.json` を変更したら `make bun`、`Gemfile` を変更したら `make bundle` を実行する。

## API の認証

`/api/v1` は `Authorization: Bearer <token>` ヘッダーで認証します（画面のログインセッションでは使えません）。トークンの有効期間は 24 時間で、パスワードを変更すると無効になります。

```bash
# トークンの発行
curl -X POST http://localhost:3000/api/v1/session -d 'session[email]=admin@example.com' -d 'session[password]=password'
# タスクの参照
curl -H "Authorization: Bearer <token>" http://localhost:3000/api/v1/tasks/1
```

## テスト

system spec で使うブラウザは、初回と Playwright の更新後にインストールする（Docker では `playwright` コンテナのブラウザを使うので不要）。

```bash
bun playwright install chromium
```

```bash
# RSpec
bundle exec rspec
bundle exec rspec spec/system/tasks_spec.rb -f d
# 型チェックと React コンポーネントの単体テスト
bun run typecheck
bun run test
```

Docker では `make rspec` を使う。引数は `ARG` で渡す。

```bash
make rspec ARG="spec/system/tasks_spec.rb -f d"
```

## sandboxモード

`-s`をつけるとsandboxモードで起動出来る。DBの変更は終了時にすべてロールバックされる

```bash
bin/rails console -s
```

## メール

開発環境には SMTP の設定がないため、タスク作成時のメールはどこにも届かない。内容は Rails のログで確認する。
`make up` で mailcatcher（<http://lvh.me:50080>）も起動するが、Rails からはまだ接続していない。

## ページネーション

kaminari の結果を props で React に渡し、`app/frontend/components/Pagination.tsx` で描画する。

## guard-rspec

```bash
make guard
```

したあとでテストファイルを編集していると自動でテスト実行を再開してくれる
