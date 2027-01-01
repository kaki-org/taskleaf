# frozen_string_literal: true

# NUL 文字は bcrypt が例外にし、SQLite の関数も正しく扱えないため、含むリクエストは入口で 400 にする
module NullCharacterRejectable
  extend ActiveSupport::Concern

  included do
    before_action :reject_null_characters
  end

  private

  def reject_null_characters
    raise ActionController::BadRequest, 'Parameters contain a null character' if null_character?(params.to_unsafe_h)
  end

  # アップロードされたファイルはファイル名だけを調べ、中身は対象にしない
  def null_character?(value)
    case value
    when String then value.include?("\0")
    when Array then value.any? { |item| null_character?(item) }
    when Hash then null_character?(value.flatten)
    when ActionDispatch::Http::UploadedFile then null_character?(value.original_filename)
    else false
    end
  end
end
