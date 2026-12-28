class VisitsController < ApplicationController
  def show
    @report = HealthReport.new(current_user.daily_records, current_user.rehab_menus)
  end

  def update
    current_user.update!(visit_note: params.expect(user: [ :visit_note ])[:visit_note].to_s)
    redirect_to visit_path, notice: "受診メモを保存しました", status: :see_other
  end
end
