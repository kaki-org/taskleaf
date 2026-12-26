# frozen_string_literal: true

# NUL 文字は bcrypt と PostgreSQL が例外にするため、含むリクエストは入口で 400 にする
module NullCharacterRejectable
  extend ActiveSupport::Concern

  included do
    before_action :reject_null_characters
  end

  private

  def reject_null_characters
    raise ActionController::BadRequest, 'Parameters contain a null character' if null_character?(params.to_unsafe_h)
  end

  # アップロードされたファイルの中身は対象にしない
  def null_character?(value)
    case value
    when String then value.include?("\0")
    when Array then value.any? { |item| null_character?(item) }
    when Hash then value.any? { |key, item| null_character?(key.to_s) || null_character?(item) }
    else false
    end
  end
end
