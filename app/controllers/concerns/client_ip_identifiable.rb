# frozen_string_literal: true

# 本番（Render）は Cloudflare の配下にあり、X-Forwarded-For の末尾には Cloudflare の IP が入る。
# request.remote_ip はその IP を返すため、Cloudflare が接続元の IP で設定するヘッダを優先する
module ClientIpIdentifiable
  private

  def client_ip
    request.headers['CF-Connecting-IP'].presence || request.remote_ip
  end
end
