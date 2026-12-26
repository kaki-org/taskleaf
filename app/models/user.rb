# frozen_string_literal: true

class User < ApplicationRecord
  API_TOKEN_LIFETIME = 24.hours

  has_secure_password
  # パスワードを変えると、発行済みの API トークンも無効になる
  generates_token_for(:api, expires_in: API_TOKEN_LIFETIME) { password_salt&.last(10) }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  # allow_nil: パスワードを変えない更新では検証しない
  validates :password, length: { minimum: 8 }, allow_nil: true
  validate :validate_password_not_including_null_character
  # admin は NOT NULL なので、空文字が nil にキャストされても保存時の 500 ではなくバリデーションエラーにする
  validates :admin, inclusion: { in: [true, false] }

  has_many :tasks, dependent: :destroy

  def self.by_letter(letter)
    where('name LIKE ?', "#{letter}%").order(:name)
  end

  # NUL 文字は bcrypt と PostgreSQL が例外にするため、一致しない資格情報として扱う
  def self.authenticate_by_credentials(email:, password:)
    credentials = { email: email.to_s, password: password.to_s }
    return if credentials.values.any? { |value| value.include?("\0") }

    authenticate_by(credentials)
  end

  # bcrypt は NUL 文字で例外になるため、ハッシュ化せずに値だけ残して検証エラーにする
  def password=(unencrypted_password)
    if unencrypted_password.to_s.include?("\0")
      @password = unencrypted_password
    else
      super
    end
  end

  private

  def validate_password_not_including_null_character
    errors.add(:password, 'に使用できない文字が含まれています') if password&.include?("\0")
  end
end
