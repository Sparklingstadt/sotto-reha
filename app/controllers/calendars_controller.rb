class CalendarsController < ApplicationController
  # `date` is the selected day. `month` moves the calendar without changing the
  # selection; on its own it selects the first day of that month.
  def show
    month = parse_month(params[:month])
    @date = parse_date(params[:date]) || month || Date.current
    @month = month || @date.beginning_of_month
    @record = current_user.daily_records.find_or_initialize_by(date: @date)
    @records = current_user.daily_records.where(date: @month.all_month).index_by(&:date)
    @menus = current_user.rehab_menus.order(:id).index_by(&:id)
  end
end
