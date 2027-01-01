# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('lib/smtp_config')

RSpec.describe SmtpConfig do
  subject(:config) { described_class.new(env) }

  let(:env) do
    {
      'SMTP_ADDRESS' => 'smtp.example.com',
      'SMTP_USER_NAME' => 'user',
      'SMTP_PASSWORD' => 'secret',
      'MAIL_FROM' => 'taskleaf@example.com'
    }
  end

  context '必須の環境変数がそろっているとき' do
    it '2525 番と STARTTLS 必須で接続する設定を返すこと' do
      expect(config).to be_configured
      expect(config.settings).to eq(
        address: 'smtp.example.com', port: 2525, user_name: 'user', password: 'secret',
        authentication: :plain, enable_starttls: true
      )
    end
  end

  context 'SMTP_PORT を指定したとき' do
    it '指定したポートを使うこと' do
      env['SMTP_PORT'] = '2587'
      expect(config.settings[:port]).to eq 2587
    end
  end

  context '必須の環境変数が欠けているとき' do
    it '足りない変数名を返し、未設定とみなすこと' do
      env.delete('SMTP_PASSWORD')
      env['MAIL_FROM'] = ' '
      expect(config).not_to be_configured
      expect(config.missing).to eq %w[SMTP_PASSWORD MAIL_FROM]
    end
  end
end
