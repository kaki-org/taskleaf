# frozen_string_literal: true

class User < ApplicationRecord
  has_secure_password

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  # allow_nil: パスワードを変えない更新では検証しない
  validates :password, length: { minimum: 8 }, allow_nil: true
  # admin は NOT NULL なので、空文字が nil にキャストされても保存時の 500 ではなくバリデーションエラーにする
  validates :admin, inclusion: { in: [true, false] }

  has_many :tasks, dependent: :destroy

  def self.by_letter(letter)
    where('name LIKE ?', "#{letter}%").order(:name)
  end
end
