class ApplicationController < ActionController::Base
  include Authentication

  stale_when_importmap_changes

  private

  def parse_date(value)
    Date.strptime(value, "%Y-%m-%d") if value.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  rescue Date::Error
    nil
  end

  def parse_month(value)
    parse_date("#{value}-01")
  end

  def trend_range
    HealthReport::RANGES.include?(params[:range]) ? params[:range] : "month"
  end
end
