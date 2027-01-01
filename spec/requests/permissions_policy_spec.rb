# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Permissions-Policy', type: :request do
  it '使わないブラウザ機能を無効にするヘッダーを返すこと' do
    get login_path

    expect(response).to have_http_status(:ok)
    expect(response.headers['Permissions-Policy'].split(', ')).to contain_exactly(
      'camera=()', 'fullscreen=(self)', 'geolocation=()', 'gyroscope=()', 'microphone=()', 'payment=()', 'usb=()'
    )
  end
end
