# frozen_string_literal: true

# User の normalizes と同じ規則で、既存のメールアドレスをそろえる
class NormalizeUsersEmail < ActiveRecord::Migration[8.1]
  class MigrationUser < ActiveRecord::Base
    self.table_name = 'users'
  end

  def up
    # SQLite の lower() は ASCII しか変換しないので、Ruby で変換する
    emails = MigrationUser.pluck(:id, :email).to_h { |id, email| [id, email.strip.downcase] }
    abort_on_duplicates(emails)

    MigrationUser.find_each { |user| user.update!(email: emails.fetch(user.id)) }
  end

  # 元の表記は残していないので戻せない。正規化済みの値は以前のコードでも使えるため、ロールバックは妨げない
  def down; end

  private

  # どちらのユーザーを残すかは自動で決められないので、何も変更せずに止める
  def abort_on_duplicates(emails)
    duplicated_ids = emails.group_by(&:last).values.select(&:many?).map { |pairs| pairs.map(&:first) }
    return if duplicated_ids.empty?

    raise "大文字・小文字や前後の空白だけが違うメールアドレスのユーザーがいます。統合してから再実行してください（ID: #{duplicated_ids.inspect}）"
  end
end
