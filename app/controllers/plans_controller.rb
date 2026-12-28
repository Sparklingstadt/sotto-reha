class PlansController < ApplicationController
  def show
    @date = parse_date(params[:date]) || Date.current
    @record = current_user.daily_records.find_or_initialize_by(date: @date)
    @menus = current_user.rehab_menus.order(:id)
  end
end
