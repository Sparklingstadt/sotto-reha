# Lets a signed-in user choose or change the ID and password.
class PasswordsController < ApplicationController
  def show
  end

  def update
    user = current_user
    input = params.expect(user: %i[login_id password password_confirmation current_password])
    if user.password_digest? && !user.check_password(input[:current_password])
      user.errors.add(:base, "今のパスワードが違います")
    elsif user.set_password(login_id: input[:login_id].to_s, password: input[:password], password_confirmation: input[:password_confirmation], keep_session: Current.session)
      return redirect_to(calendar_path, notice: "IDとパスワードを保存しました", status: :see_other)
    end
    render :show, status: :unprocessable_content
  end
end
