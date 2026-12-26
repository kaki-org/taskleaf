# frozen_string_literal: true

class User < ApplicationRecord
  API_TOKEN_LIFETIME = 24.hours

  has_secure_password
  # パスワードを変えると、発行済みの API トークンも無効になる
  generates_token_for(:api, expires_in: API_TOKEN_LIFETIME) { password_salt&.last(10) }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  # admin は NOT NULL なので、空文字が nil にキャストされても保存時の 500 ではなくバリデーションエラーにする
  validates :admin, inclusion: { in: [true, false] }

  has_many :tasks, dependent: :destroy

  def self.by_letter(letter)
    where('name LIKE ?', "#{letter}%").order(:name)
  end
end
