# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## プロジェクト概要

TaskleafはRuby 4.1.0 / Rails 8.1（`config.load_defaults 8.0`）/ SQLite（本番は Turso）で構築されたタスク管理Webアプリケーションです。「現場で使える Ruby on Rails 5速習実践ガイド」をベースとした学習プロジェクトで、継続的にアップデートされています。ユーザー認証、タスクのCRUD操作、CSV インポート/エクスポート、メール通知をサポートしています。

## 開発コマンド

### ローカル開発（Dockerなし）
```bash
# 初期セットアップ
bun install
bin/setup --skip-server

# 開発サーバーの起動（Rails と Vite の dev server）
bin/rails server
bin/vite dev

# データベース操作
bundle exec rails db:migrate
bundle exec rails db:reset
bundle exec rails db:seed

# フロントエンドの型チェック
bun run typecheck
```

### Docker開発
```bash
# プロジェクト初期化
make init

# 全サービス起動
make up

# コンソールアクセス
make c

# テスト実行
make rspec
# または引数付きで
make rspec ARG="spec/models/task_spec.rb"

# リンティング
make rubocop

# テスト監視
make guard
```

### テスト
```bash
# テスト用 DB の準備（シード済みのテスト DB を空に戻すときも同じ）
RAILS_ENV=test bundle exec rails db:schema:load

# 全テスト実行
bundle exec rspec

# 特定のテストファイルを実行
bundle exec rspec spec/models/task_spec.rb

# ドキュメント形式で実行
bundle exec rspec --format documentation

# カバレッジレポート生成（coverage/に出力）
COVERAGE=true bundle exec rspec

# フロントエンドの単体テスト（Vitest。app/frontend/**/*.test.ts(x)）
bun run test
```

### リンティングとコード品質
```bash
# RuboCop実行
bundle exec rubocop

# 違反の自動修正
bundle exec rubocop -A

# セキュリティスキャン
bundle exec brakeman
```

## アーキテクチャと主要コンポーネント

### 主要モデル
- **User**: `has_secure_password`による認証、多数のタスクを持つ
- **Task**: 名前/説明を持つメインエンティティ、ユーザーに属し、CSV インポート/エクスポートをサポート
- **Contact**: 連絡先管理用の追加モデル

### コントローラー
- **TasksController**: CSV エクスポート、Ransack による検索、Kaminari によるページネーション機能を持つメインCRUDインターフェース
- **SessionsController**: 認証処理
- **Admin名前空間**: 管理者ユーザー向けのユーザー管理
- **API::V1名前空間**: タスク用のJSON API

### モジュラーモノリス（Packwerk）
- `packs/admin/` — 管理者機能を独立パッケージとして分離
- `packwerk check`で依存関係の違反を検出（CI でも実行）
- 各パッケージの`package.yml`で`enforce_dependencies: true`を設定
- パックから参照できるルートの定数は、先頭 5 行以内に`# pack_public: true`を付けたファイルのものだけ（`enforce_privacy: true`）

### 主要機能
- **認証**: Railsの`has_secure_password`を使用したセッションベース認証
- **検索**: タスクフィルタリング用のRansack gem
- **ページネーション**: タスク一覧用のKaminari gem
- **ファイルアップロード**: タスク画像用のActive Storage
- **CSV操作**: Taskモデルでのカスタムインポート/エクスポート機能
- **メール**: タスク作成通知付きのActionMailer
- **バックグラウンドジョブ**: Active Job の既定アダプタ `:async` を使用（プロセスを再起動すると未処理のジョブは失われる）
- **国際化**: 日本語ロケールサポート（`config.i18n.default_locale = :ja`）

### フロントエンド
- **画面**: inertia-rails + React (TypeScript)。ページは `app/frontend/pages/`、共通ヘッダは `app/frontend/layouts/AppLayout.tsx`
- **CSSフレームワーク**: Bootstrap 5（SCSS を Vite で読み込む）
- **ビルドツール**: vite_rails（Vite は Node で起動する）。パッケージ管理は Bun
- 設計の経緯は `docs/design/1838-inertia-rails.md`

### データベース
- **SQLite**: 開発・テストのデータベース（`storage/*.sqlite3`）
- **Turso（libSQL）**: 本番のデータベース。`lib/turso` のアダプタが sqlite3 アダプタを継承して HTTP で接続する
- **Active Storage**: ファイル添付

### テストスタック
- **RSpec**: メインのテストフレームワーク
- **Capybara**: Playwrightドライバーを使った統合テスト
- **FactoryBot**: テストデータ生成
- **SimpleCov**: コードカバレッジレポート
- **Guard**: 自動テスト実行
- **Vitest + Testing Library**: React コンポーネントの単体テスト。`@inertiajs/react` は `app/frontend/test/inertiaMock.tsx` に差し替える

### 開発環境
プロジェクトはローカルとDockerベースの開発の両方をサポートしています：
- Mailcatcherサービスを含むDocker Compose
- Dockerコマンドのショートカット用のMakefile
- 自動テスト実行用のGuard
- http://lvh.me:50080 でのメールテスト用Mailcatcher（Rails 側の SMTP 設定がなく、まだ接続していない）

### ブランチ運用
- ブランチは `main` のみ。PR は `main` ベースで作る
- `main` へのマージごとに Release Drafter がリリースを公開する

### デプロイメント
- Render.com（PaaS）にデプロイ
- Turso（DaaS）でホストされるデータベース
- mainブランチへのマージでの自動デプロイ

## コードパターン

### モデルパターン
- スコープの使用（例：`Task.recent`）
- CSV操作とRansack設定用のクラスメソッド
- 日本語エラーメッセージを含むカスタムバリデーション
- dependent destroyを含むActiveRecordアソシエーション

### コントローラーパターン
- インスタンス変数設定用の`before_action`
- 全操作での現在ユーザースコープ
- 複数フォーマット（HTML/CSV）用のrespond_toブロック
- 明示的なpermitリストを持つストロングパラメータ

### ビューパターン
- コントローラは `render inertia: 'Tasks/Index', props: {...}` で React のページに props を渡す
- ログインユーザーは `inertia_share`、flash は inertia-rails の `flash_keys` で全ページに渡す
- バリデーションエラーは `redirect_to ..., inertia: { errors: model.errors.to_hash(true) }` で返し、フォームは `useForm` で扱う
- 統一されたUI用のBootstrapコンポーネント
- ページネーションは kaminari の結果を props で渡し、`Pagination` コンポーネントで描画する

### RuboCopルール
- `Style/AsciiComments: false` — 日本語コメントを許可
- RSpecコンテキストで日本語パターン許可（`時$`, `とき$`, `場合$`）
- `RSpec/MessageSpies: receive`スタイルを使用
- `Layout/LineLength: 190`

### 設定
- デフォルトロケールとしての日本語
- config/environments/での環境固有設定
- モダンなJavaScript/CSSワークフロー用に設定されたアセットパイプライン