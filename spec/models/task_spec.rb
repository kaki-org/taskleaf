# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Task do
  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(30) }

    it 'is invalid without a name' do
      task = build(:task, name: nil)
      expect(task).not_to be_valid
      expect(task.errors[:name]).to include('を入力してください')
    end

    context 'when name includes a comma' do
      let(:task) { build(:task, name: 'Task with, comma') }

      it 'is invalid' do
        expect(task).not_to be_valid
        expect(task.errors[:name]).to include('にカンマを含める事はできません')
      end
    end
  end

  describe '画像の検証' do
    let(:task) { build(:task) }
    let(:png) { Rails.root.join('spec/factories/redkaki.png').binread }

    def attach(content, filename, content_type)
      task.image.attach(io: StringIO.new(content), filename:, content_type:)
    end

    it 'PNG・JPEG・GIFを添付できること' do
      { 'a.png' => png, 'a.jpg' => "\xFF\xD8\xFF\xE0".b, 'a.gif' => 'GIF89a' }.each do |filename, content|
        attach(content, filename, 'application/octet-stream')
        expect(task).to be_valid, filename
      end
    end

    it '画像以外のファイルは添付できないこと' do
      attach('hello', 'a.txt', 'text/plain')
      expect(task).not_to be_valid
      expect(task.errors[:image]).to eq(['はPNG・JPEG・GIFのいずれかを選択してください'])
    end

    it '拡張子と種類をPNGに偽装した実行ファイルは添付できないこと' do
      attach("\x7FELF\x02\x01\x01".b.ljust(64, "\0"), 'a.png', 'image/png')
      expect(task).not_to be_valid
    end

    it 'SVGは添付できないこと' do
      attach('<svg xmlns="http://www.w3.org/2000/svg"></svg>', 'a.svg', 'image/svg+xml')
      expect(task).not_to be_valid
    end

    it '5MBちょうどは添付でき、1バイトでも超えると添付できないこと' do
      attach(png.ljust(5.megabytes, "\0"), 'a.png', 'image/png')
      expect(task).to be_valid

      attach(png.ljust(5.megabytes + 1, "\0"), 'a.png', 'image/png')
      expect(task).not_to be_valid
      expect(task.errors[:image]).to eq(['は5MB以下にしてください'])
    end

    it '署名付きIDで渡したファイルも中身の種類で検証すること' do
      blob = ActiveStorage::Blob.create_before_direct_upload!(filename: 'a.png', byte_size: 64, checksum: 'x', content_type: 'image/png')
      blob.service.upload(blob.key, StringIO.new("\x7FELF\x02\x01\x01".b.ljust(64, "\0")))
      task.image = blob.signed_id
      expect(task).not_to be_valid
    end

    it '制限を加える前に添付された画像があっても、名称を変更できること' do
      attach('hello', 'a.txt', 'text/plain')
      task.save!(validate: false)
      expect(described_class.find(task.id).update(name: '変更後')).to be(true)
    end
  end

  describe 'associations' do
    let(:user) { create(:user) }
    let(:tasks) { create_list(:task, 2, user:, name: 'rspec test') }

    it 'can have multiple tasks' do
      expect(tasks.count).to eq(2)
      expect(user.tasks.where(name: 'rspec test').count).to eq(2)
    end

    it { is_expected.to belong_to(:user) }
    it { is_expected.to have_one_attached(:image) }
  end

  describe 'scopes' do
    describe '.recent' do
      let!(:old_task) { create(:task, created_at: 1.day.ago) }
      let!(:new_task) { create(:task) }

      it 'orders tasks by created_at in descending order' do
        expect(old_task.created_at).to be < new_task.created_at
        expect(described_class.recent.first).to eq(new_task)
      end
    end
  end

  describe '.csv_attributes' do
    it 'returns an array of attribute names' do
      expect(described_class.csv_attributes).to eq(%w[name description created_at updated_at])
    end
  end

  describe '.generate_csv' do
    it 'generates a CSV file with all tasks' do
      task1 = create(:task, name: 'Task 1', description: 'Description 1')
      task2 = create(:task, name: 'Task 2', description: 'Description 2')

      csv = described_class.generate_csv
      expected_csv1 = "Task 1,Description 1,#{task1.created_at},#{task1.updated_at}"
      expected_csv2 = "Task 2,Description 2,#{task2.created_at},#{task2.updated_at}"

      expect(csv).to include(expected_csv1)
      expect(csv).to include(expected_csv2)
    end
  end

  describe '.import' do
    let(:user) { create(:user) }
    let(:file) { fixture_file_upload('tasks.csv', 'text/csv') }

    it 'imports tasks from a CSV file' do
      expect do
        user.tasks.import(file)
      end.to change(described_class, :count).by(4)

      expect(described_class.last.name).to eq('uploader')
    end

    it 'ignores created_at and updated_at in the CSV' do
      freeze_time do
        user.tasks.import(file)
        expect(user.tasks.find_by!(name: 'uploader')).to have_attributes(created_at: Time.current, updated_at: Time.current)
      end
    end

    it 'returns an empty array on success' do
      expect(user.tasks.import(file)).to eq([])
    end

    context 'when the CSV contains an invalid row' do
      let!(:user) { create(:user) }
      let(:invalid_file) { fixture_file_upload('tasks_invalid.csv', 'text/csv') }

      it 'rolls back all rows and returns errors' do
        result = nil
        expect do
          result = user.tasks.import(invalid_file)
        end.not_to change(described_class, :count)

        expect(result).not_to be_empty
        expect(result.first).to include('行目')
      end
    end
  end

  describe '.ransackable_attributes' do
    it 'returns an array of attribute names' do
      expect(described_class.ransackable_attributes).to eq(%w[name created_at])
    end
  end

  describe '.ransackable_associations' do
    it 'returns an empty array' do
      expect(described_class.ransackable_associations).to eq([])
    end
  end
end
