# Averages, chart points and advice computed from a user's records.
class HealthReport
  TrendPoint = Data.define(:label, :condition, :mood, :count)
  Insight = Data.define(:tone, :title, :body)
  Stats = Data.define(:count, :condition, :mood, :sleep, :load)

  RANGES = %w[week month year].freeze
  CRISIS_WORDS = /死にたい|消えたい|自傷|生きていたくない|終わりにしたい/
  ELEVATED_WORDS = /眠らなくても平気|考えが止まらない|予定を詰め|買い物|浪費|話し続け|万能|イライラ/

  attr_reader :records, :today

  def initialize(records, menus, today: Date.current)
    @records = records.sort_by(&:date)
    @menus_by_id = menus.index_by(&:id)
    @today = today
  end

  def trend_points(range)
    range == "year" ? monthly_points : daily_points(range == "week" ? 7 : 30)
  end

  def stats
    recent = recent_records(30)
    Stats.new(
      count: recent.size,
      condition: average(recent.map(&:condition)),
      mood: average(recent.map(&:mood)),
      sleep: average(recent.map(&:sleep_hours).select(&:positive?)),
      load: recent.sum { |record| record.exercise_load(@menus_by_id) }
    )
  end

  def latest_diaries
    records.select { |record| record.note.present? }.last(4).reverse
  end

  def next_appointment
    records.find { |record| record.is_appointment? && record.date >= today }
  end

  def last_appointment
    records.reverse_each.find { |record| record.is_appointment? && record.date < today }
  end

  def insights
    recent = recent_records(14)
    return [ Insight.new("calm", "記録を始めましょう", "数日分の体調・気分・睡眠を記録すると、変化の手がかりを表示します。") ] if recent.empty?

    found = [
      (crisis_insight if crisis?(recent)),
      (elevated_mood_insight if elevated_mood?(recent)),
      (low_days_insight if low_days?(recent)),
      (dizziness_insight if recent.last(7).count { |record| record.dizziness >= 2 } >= 2),
      (overload_insight if overloaded?(recent))
    ].compact
    found.presence || [ steady_insight ]
  end

  private

  def recent_records(days)
    records.select { |record| record.date.between?(today - (days - 1), today) }
  end

  def average(values)
    values.empty? ? 0 : values.sum.fdiv(values.size)
  end

  def monthly_points
    by_month = records.group_by { |record| record.date.beginning_of_month }
    11.downto(0).map do |offset|
      month = today.beginning_of_month << offset
      items = by_month.fetch(month, [])
      TrendPoint.new(
        label: "#{month.month}月",
        condition: (average(items.map(&:condition)) if items.any?),
        mood: (average(items.map(&:mood)) if items.any?),
        count: items.size
      )
    end
  end

  def daily_points(days)
    by_date = records.index_by(&:date)
    ((today - (days - 1))..today).map do |date|
      record = by_date[date]
      TrendPoint.new(label: "#{date.month}/#{date.day}", condition: record&.condition, mood: record&.mood, count: record ? 1 : 0)
    end
  end

  def crisis?(recent)
    recent.any? { |record| record.note.match?(CRISIS_WORDS) }
  end

  def elevated_mood?(recent)
    last5 = recent.last(5)
    return false if last5.count { |record| record.mood >= 4 } < 3

    last5.count { |record| record.sleep_hours.positive? && record.sleep_hours < 6 } >= 2 ||
      recent.any? { |record| record.note.match?(ELEVATED_WORDS) }
  end

  def low_days?(recent)
    last7 = recent.last(7)
    last7.count { |record| record.mood <= 2 } >= 3 || last7.count { |record| record.condition <= 2 } >= 4
  end

  def overloaded?(recent)
    recent.last(7).count { |record| record.condition <= 2 && record.exercise_load(@menus_by_id) >= 30 } >= 2
  end

  def crisis_insight
    Insight.new("urgent", "今すぐ、ひとりで抱えないでください", "日記に強いつらさを示す言葉があります。差し迫った危険がある場合は119へ。主治医、身近な人、こころの健康相談統一ダイヤル（0570-064-556）にも連絡してください。")
  end

  def elevated_mood_insight
    Insight.new("watch", "気分の高まりを主治医と確認してみましょう", "気分が高い記録と睡眠の短さ・日記の変化が重なっています。躁状態とは断定できませんが、早めに主治医へ共有できると安心です。薬は自己判断で変更しないでください。")
  end

  def low_days_insight
    Insight.new("care", "低調な日が続いています", "気分や体調が低い記録が続いています。予定や運動を減らし、休息を優先できるか検討してください。つらさが強まる場合は次回を待たず医療者へ相談してください。")
  end

  def dizziness_insight
    Insight.new("watch", "めまいの記録が増えています", "めまいがある日が複数あります。急に立ち上がらず、医療者から指示された水分・塩分・生活上の対応を優先してください。失神や強い症状があれば受診先へ相談してください。")
  end

  def overload_insight
    Insight.new("care", "体調に対して運動負荷が高めです", "体調が低い日に運動負荷が高い記録があります。次回は軽いメニューだけにするか休息日にする目安を、主治医やリハビリ担当者と相談してください。")
  end

  def steady_insight
    Insight.new("calm", "大きな偏りは見つかっていません", "記録上は急な変化が目立ちません。睡眠・気分・めまいも続けて記録し、自分の普段の状態を知る材料にしましょう。")
  end
end
