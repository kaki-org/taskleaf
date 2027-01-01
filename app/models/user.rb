# frozen_string_literal: true

# pack_public: true

class User < ApplicationRecord
  API_TOKEN_LIFETIME = 24.hours

  has_secure_password
  # パスワードを変えると、発行済みの API トークンも無効になる
  generates_token_for(:api, expires_in: API_TOKEN_LIFETIME) { session_fingerprint }

  # 保存する値だけでなく、find_by や authenticate_by の検索条件にも適用される
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true
  # 空のときは presence のエラーだけを出す
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  # allow_nil: パスワードを変えない更新では検証しない
  validates :password, length: { minimum: 8 }, allow_nil: true
  # admin は NOT NULL なので、空文字が nil にキャストされても保存時の 500 ではなくバリデーションエラーにする
  validates :admin, inclusion: { in: [true, false] }

  has_many :tasks, dependent: :destroy

  def self.by_letter(letter)
    where('name LIKE ?', "#{letter}%").order(:name)
  end

  def self.authenticate_by_credentials(email:, password:)
    authenticate_by(email: email.to_s, password: password.to_s)
  end

  # パスワードを変えるたびに変わる値。ログイン後にパスワードが変わったかどうかの照合に使う
  def session_fingerprint
    password_salt&.last(10)
  end
end
