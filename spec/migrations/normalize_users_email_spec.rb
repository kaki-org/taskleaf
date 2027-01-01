# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/migrate/20270101081500_normalize_users_email')

RSpec.describe NormalizeUsersEmail do
  let(:migration) { described_class.new }

  # モデルの normalizes を通さずに、移行前のデータを作る
  def create_legacy_user(email)
    user = create(:user)
    described_class::MigrationUser.find(user.id).update!(email:)
    user
  end

  def raw_email(user)
    described_class::MigrationUser.find(user.id).email
  end

  it '既存のメールアドレスを正規化し、ログインできるようにすること' do
    user = create_legacy_user(' Foo@Example.com ')
    migration.up

    expect(raw_email(user)).to eq 'foo@example.com'
    expect(User.authenticate_by_credentials(email: 'Foo@Example.com', password: 'password')).to eq user
  end

  it '正規化すると重複する場合は、何も変更せずに対象のIDを示して止まること' do
    other = create_legacy_user('Other@Example.com')
    users = [create_legacy_user('Foo@Example.com'), create_legacy_user('foo@example.com')]

    expect { migration.up }.to raise_error(/#{Regexp.escape(users.map(&:id).inspect)}/)
    expect(raw_email(other)).to eq 'Other@Example.com'
  end
end
