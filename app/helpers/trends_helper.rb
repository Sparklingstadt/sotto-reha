module TrendsHelper
  RANGE_LABELS = { "week" => "週", "month" => "月", "year" => "年" }.freeze
  RANGE_TITLES = { "week" => "直近7日", "month" => "直近30日", "year" => "直近12か月" }.freeze

  # Positions on the 760 x 240 condition and mood chart.
  class TrendChart
    WIDTH = 760
    HEIGHT = 240
    LEFT = 45
    RIGHT = 18
    TOP = 20
    BOTTOM = 42

    attr_reader :points

    def initialize(points)
      @points = points
    end

    def x(index)
      (LEFT + index * (WIDTH - LEFT - RIGHT).fdiv([ 1, points.size - 1 ].max)).round(2)
    end

    def y(value)
      (TOP + (5 - value) * (HEIGHT - TOP - BOTTOM) / 4.0).round(2)
    end

    def line(attribute)
      points.each_with_index.filter_map do |point, index|
        value = point.public_send(attribute)
        "#{x(index)},#{y(value)}" if value
      end.join(" ")
    end

    def data? = points.any? { |point| point.count.positive? }
  end

  def label_shown?(index, size)
    size <= 14 || (index % 5).zero? || index == size - 1
  end

  def dizziness_bar_class(value, range)
    if value >= 3 && range != "year" then "strong"
    elsif value.positive? then "present"
    else "none"
    end
  end

  def dizziness_bar_height(value, max)
    value.zero? ? 3 : [ 10, value * 100.0 / max ].max.round(2)
  end

  def dizziness_period(report)
    pattern = report.yearly? ? "%Y年%-m月" : "%Y/%-m/%-d"
    [ report.period_start, report.period_end ].map { |date| date.strftime(pattern) }.join("〜")
  end
end
