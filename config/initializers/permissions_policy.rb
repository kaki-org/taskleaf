# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# このアプリで使わないブラウザ機能を無効にする。
# Rails の config.permissions_policy は旧名の Feature-Policy ヘッダーを送るため、
# Permissions-Policy は既定のレスポンスヘッダーとして直接指定する。
# https://developer.mozilla.org/docs/Web/HTTP/Reference/Headers/Permissions-Policy
Rails.application.config.action_dispatch.default_headers['Permissions-Policy'] = [
  'camera=()',
  'fullscreen=(self)',
  'geolocation=()',
  'gyroscope=()',
  'microphone=()',
  'payment=()',
  'usb=()'
].join(', ')
