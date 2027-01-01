# frozen_string_literal: true

require_relative 'boot'

require 'rails/all'
require 'csv'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

# database.yml の adapter: turso。接続設定の検証より前に登録しておく
ActiveRecord::ConnectionAdapters.register('turso', 'Turso::Adapter', File.expand_path('../lib/turso/adapter', __dir__))

module Taskleaf
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.0

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks turso])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.eager_load_paths << Rails.root.join("extras")

    # 画面・CSV の日時と、検索条件の日付は日本時間で扱う。DB には UTC で保存する
    config.time_zone = 'Tokyo'
    config.i18n.default_locale = :ja
  end
end
