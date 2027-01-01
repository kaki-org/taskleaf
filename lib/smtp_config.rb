# frozen_string_literal: true

# 本番のメール送信（SMTP）の設定を環境変数から組み立てる。
# config/environments/production.rb から起動時に読むので、Rails の autoload に頼らない
class SmtpConfig
  REQUIRED = %w[SMTP_ADDRESS SMTP_USER_NAME SMTP_PASSWORD MAIL_FROM].freeze
  # Render の無料プランは 25 / 465 / 587 番への送信を止めているため、2525 番を既定にする
  DEFAULT_PORT = 2525

  def initialize(env = ENV)
    @env = env
  end

  def missing
    REQUIRED.select { |key| @env[key].to_s.strip.empty? }
  end

  def configured?
    missing.empty?
  end

  def settings
    {
      address: @env.fetch('SMTP_ADDRESS'),
      port: port,
      user_name: @env.fetch('SMTP_USER_NAME'),
      password: @env.fetch('SMTP_PASSWORD'),
      authentication: :plain,
      # STARTTLS に対応しないサーバーへは平文で認証情報を送らず、エラーにする
      enable_starttls: true
    }
  end

  private

  def port
    value = @env['SMTP_PORT'].to_s.strip
    value.empty? ? DEFAULT_PORT : Integer(value, 10)
  end
end
