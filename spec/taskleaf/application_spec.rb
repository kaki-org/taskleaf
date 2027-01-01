# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Taskleaf::Application do
  # spec は空の DB を前提にしている。db:prepare が seeds を実行しても空のままであることを確かめる
  it 'テスト環境では seeds を読み込んでもレコードを作らない' do
    expect { Rails.application.load_seed }.not_to(change { [User.count, Task.count] })
  end
end
