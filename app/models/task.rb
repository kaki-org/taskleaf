# frozen_string_literal: true

class Task < ApplicationRecord
  # 変更するときは TaskForm.tsx の IMAGE_ACCEPT も合わせる
  IMAGE_CONTENT_TYPES = %w[image/png image/jpeg image/gif].freeze
  MAX_IMAGE_SIZE = 5.megabytes

  # before_validation :set_nameless_name
  validates :name, presence: true
  validates :name, length: { maximum: 30 }
  validate :validate_name_not_including_comma
  validate :validate_not_including_null_character
  # 制限を加える前に添付された画像があっても名称などを編集できるよう、添付を変えるときだけ検証する
  validate :validate_image, if: -> { attachment_changes['image'] && image.attached? }

  belongs_to :user
  has_one_attached :image

  def display_name
    if name.length > 20
      "#{name[0...17]}..."
    else
      name
    end
  end

  scope :recent, -> { order(created_at: :desc) }

  class << self
    def csv_attributes
      %w[name description created_at updated_at]
    end

    def generate_csv
      CSV.generate(headers: true) do |csv|
        csv << csv_attributes
        find_each do |task|
          csv << csv_attributes.map { |attr| task.send(attr) }
        end
      end
    end

    # 作成日時・更新日時は書き換えられないよう、エクスポートの項目より狭める
    def csv_import_attributes
      %w[name description]
    end

    def import(file)
      return ['ファイルを選択してください'] unless file.respond_to?(:path)

      errors = []
      transaction do
        CSV.foreach(file.path, headers: true).with_index(2) do |row, line|
          task = new(row.to_hash.slice(*csv_import_attributes))
          next if task.save

          errors << "#{line}行目: #{task.errors.full_messages.join(', ')}"
        end
        raise ActiveRecord::Rollback if errors.any?
      end
      errors
    rescue CSV::MalformedCSVError
      ['CSVファイルの形式が正しくありません']
    end

    def ransackable_attributes(_auth_object = nil)
      %w[name created_at]
    end

    def ransackable_associations(_auth_object = nil)
      []
    end
  end

  private

  def validate_name_not_including_comma
    errors.add(:name, 'にカンマを含める事はできません') if name&.include?(',')
  end

  # SQLite は NUL 文字を保存できるが、length() などの関数がそこで打ち切るため受け付けない
  def validate_not_including_null_character
    %i[name description].each do |attribute|
      errors.add(attribute, 'に使用できない文字が含まれています') if self[attribute]&.include?("\0")
    end
  end

  # content_type はファイルの先頭から Active Storage が判定した値で、拡張子を変えた実行ファイルなども弾ける
  def validate_image
    errors.add(:image, 'はPNG・JPEG・GIFのいずれかを選択してください') unless image.content_type.in?(IMAGE_CONTENT_TYPES)
    errors.add(:image, "は#{MAX_IMAGE_SIZE / 1.megabyte}MB以下にしてください") if image.byte_size > MAX_IMAGE_SIZE
  end
end
