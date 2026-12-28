module ApplicationHelper
  CONDITION_FACES = %w[😣 😕 😐 🙂 😊].freeze
  MOOD_LABELS = %w[かなり低い 低い ふつう 高い かなり高い].freeze
  INTENSITY_LABELS = { "light" => "軽い", "standard" => "標準", "complex" => "複雑" }.freeze
  INSIGHT_MARKS = { "urgent" => "!", "watch" => "△", "care" => "○", "calm" => "✓" }.freeze

  def navigation_items
    [
      { path: calendar_path, active: controller_name == "calendars", label: "カレンダー", short: "予定", icon: "▦" },
      { path: plan_path(date: @date || Date.current), active: controller_name == "plans", label: "メニュー選択", short: "選択", icon: "✦", plan: true },
      { path: menus_path, active: controller_name == "menus", label: "メニュー一覧", short: "一覧", icon: "☷" },
      { path: trends_path, active: controller_name == "trends", label: "体調グラフ", short: "グラフ", icon: "⌁" },
      { path: visit_path, active: controller_name == "visits", label: "受診ノート", short: "受診", icon: "＋" }
    ]
  end

  def navigation_link(item, mobile: false)
    link_to item[:path], class: { active: item[:active] }, aria: { current: ("page" if item[:active]) }, data: { plan_link: item[:plan] } do
      tag.span(item[:icon], class: ("nav-icon" unless mobile)) + (mobile ? item[:short] : item[:label])
    end
  end

  def page_heading(title:, eyebrow:, description:, css: nil, &actions)
    tag.div(class: [ "page-heading", css ]) do
      tag.div(tag.p(eyebrow, class: "eyebrow") + tag.h1(title) + tag.p(description)) + (capture(&actions) if actions)
    end
  end

  def intensity_class(intensity) = "intensity-#{intensity}"

  # Drafts belong to one user, in case several people share a browser.
  def draft_key(date) = "sotto-reha:record-draft:#{current_user_id}:#{date}"

  def current_user_id = Current.user.id

  def slash_date(date) = date.strftime("%Y/%m/%d")

  def plain_number(value) = value % 1 == 0 ? value.to_i : value

  # Rounds first because format alone turns 3.25 into 3.2.
  def one_decimal(value, present) = present ? format("%.1f", value.round(1)) : "–"
end
