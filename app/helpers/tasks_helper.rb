# frozen_string_literal: true

module TasksHelper
  # Rinku は HTML をエスケープも無害化もしないため、ERB と同じく先にエスケープしてから改行とリンクを付ける
  def task_description_html(description)
    html = simple_format(ERB::Util.h(description), {}, sanitize: false, wrapper_tag: 'div')
    # 既定ではドットのないホスト（http://localhost:3000 など）がリンクにならないため、フラグで対象に含める
    Rinku.auto_link(html, :all, nil, nil, Rinku::AUTOLINK_SHORT_DOMAINS)
  end
end
