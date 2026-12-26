# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  describe 'validations' do
    subject { build(:user) }

    it { is_expected.to be_valid }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    it { is_expected.to validate_length_of(:password).is_at_least(8) }

    it 'パスワードを変えない更新では、パスワードの長さを検証しないこと' do
      user = described_class.find(create(:user).id)
      expect(user.update(name: '変更後の名前')).to be true
    end
  end

  describe 'associations' do
    it { is_expected.to have_many(:tasks).dependent(:destroy) }
  end

  describe 'filter name by letter' do
    let(:smith) { create(:user, name: 'Smith') }
    let(:jones) { create(:user, name: 'Jones') }
    let(:johnson) { create(:user, name: 'Johnson') }

    context 'when matching letters' do
      it 'returns a sorted array of results that match' do
        expect(described_class.by_letter('J')).to eq [johnson, jones]
      end
    end

    context 'when non-matching letters' do
      it 'does not return users that do not match' do
        expect(described_class.by_letter('J')).not_to include smith
      end
    end
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:user)).to be_valid
    end
  end
end
