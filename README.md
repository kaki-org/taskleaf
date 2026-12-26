# README

## 2025/03/27

古い内容ですが、github actionsの利用量カウントから除外させたいので一旦publicにします。

## 概要

<https://taskleaf-spc0.onrender.com/>

[現場で使える Ruby on Rails 5速習実践ガイド](https://book.mynavi.jp/ec/products/detail/id=93905)の成果物をどんどんアップデートしていく学習用リポジトリ。
タスク管理サイト。

## Stack

[![codecov](https://codecov.io/gh/kakikubo/taskleaf/graph/badge.svg?token=JXU7YSO6G1)](https://codecov.io/gh/kakikubo/taskleaf)
[![Ruby](https://img.shields.io/badge/ruby-4.0.10-blue.svg)](https://www.ruby-lang.org/)
[![Rails](https://img.shields.io/badge/rails-8.1.0-blue.svg)](https://rubyonrails.org/)
[![Valkey](https://img.shields.io/badge/valkey-8.1.1-blue.svg)](https://github.com/valkey-io/valkey)
[![PostgreSQL](https://img.shields.io/badge/postgresql-18.4-blue.svg)](https://www.postgresql.org)

## Environments

- PaaS <https://render.com>
- DaaS <https://supabase.io>

PaaSとして<render.com>を、さらにDaaSとして<supabase.io>を使っている。
masterにマージする事でデプロイが走るようになっている。

## ローカル開発環境の整備

Dockerを使わない場合は以下の通り

```bash
# .envrc
export PGSQL_HOST=pgsql.lvh.me
export DYLD_LIBRARY_PATH=$(brew --prefix postgresql@14)/lib/postgresql@14
export REDIS_URL='redis://redis.lvh.me:16379'
```

dbとredisは起動しておく

```bash
docker compose up -d db redis
```

初回は`bin/setup`を叩く

```bash
bin/setup
```

起動してみる

```bash
bundle exec rails s
```

rubymineの場合は環境変数に以下を指定しておく

```plain
REDIS_PORT=16379;PGSQL_HOST=pgsql.lvh.me
```

## トラブルシューティング

### pgsql コンテナが起動しない（PostgreSQL 18 移行）

PostgreSQL 18 系イメージはデータをメジャーバージョン別サブディレクトリに配置する形式へ変更された（[docker-library/postgres#1259](https://github.com/docker-library/postgres/pull/1259)）。
17 以前で初期化した `pgsql-data` ボリュームが残っていると、ログに以下が出て `pgsql` が起動しない。

```plain
Error: in 18+, these Docker images are configured to store database data in a
       format which is compatible with "pg_ctlcluster" ...
```

ローカルの開発用データは seeds で再生成できるため、ボリュームを破棄して作り直す。

```bash
docker compose down -v            # pgsql-data を含むボリュームを破棄
docker compose up -d pgsql redis
RAILS_ENV=development bundle exec rails db:setup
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
