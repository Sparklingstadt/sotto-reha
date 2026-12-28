class RecordsController < ApplicationController
  before_action :set_date

  def update
    save_record(health_attributes)
    flash[:saved_date] = @date.to_s
    redirect_to calendar_path(date: @date), notice: "記録を保存しました", status: :see_other
  end

  def appointment
    active = ActiveModel::Type::Boolean.new.cast(params[:active]) || false
    save_record(is_appointment: active)
    redirect_to calendar_path(date: @date), notice: active ? "通院日を登録しました" : "通院日を解除しました", status: :see_other
  end

  def destroy
    record = current_user.daily_records.find_by(date: @date)
    record&.clear_health_record!
    flash[:saved_date] = @date.to_s
    notice = record&.is_appointment? ? "記録を削除しました（通院日は残しています）" : "記録を削除しました"
    redirect_to calendar_path(date: @date), notice:, status: :see_other
  end

  private

  def set_date
    @date = parse_date(params[:date]) or head(:bad_request)
  end

  def save_record(attributes)
    current_user.daily_records.find_or_initialize_by(date: @date).update!(attributes)
  rescue ActiveRecord::RecordNotUnique
    # Another request created the day's record first.
    current_user.daily_records.find_by!(date: @date).update!(attributes)
  end

  def health_attributes
    input = params.expect(record: [ :task_ids, :note, :condition, :mood, :sleep_hours, :dizziness, completed_ids: [] ])
    {
      task_ids: ids(input[:task_ids].to_s.split(",")),
      completed_ids: ids(input[:completed_ids]),
      note: input[:note].to_s,
      condition: integer(input[:condition], within: 1..5, default: 3),
      mood: integer(input[:mood], within: 1..5, default: 3),
      sleep_hours: input[:sleep_hours].to_f.clamp(0, 24),
      dizziness: integer(input[:dizziness], within: 0..3, default: 0),
      has_health_record: true
    }
  end

  def ids(values)
    Array(values).filter_map { |value| Integer(value, 10, exception: false) }.uniq
  end

  def integer(value, within:, default:)
    (Integer(value.to_s, 10, exception: false) || default).clamp(within)
  end
end
