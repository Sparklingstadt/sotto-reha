class TrendsController < ApplicationController
  def show
    @range = trend_range
    records = current_user.daily_records.to_a
    @report = HealthReport.new(records, current_user.rehab_menus)
    # The arrow buttons send `go`; the date field sends `until`.
    @until = params[:go].presence || params[:until].presence
    @dizziness = DizzinessReport.new(records, range: @range, cursor: parse_date(@until) || parse_month(@until))
  end
end
