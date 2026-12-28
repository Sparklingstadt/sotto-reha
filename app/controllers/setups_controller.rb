# Where an invitation or reset link leads.
class SetupsController < ApplicationController
  layout "signin"

  allow_unauthenticated_access

  before_action :set_user

  def show
  end

  def update
    input = params.expect(user: %i[login_id password password_confirmation])
    login_id = @user.new_record? ? input[:login_id].to_s : @user.login_id
    if @user.set_password(login_id:, password: input[:password], password_confirmation: input[:password_confirmation])
      redirect_to signin_path, notice: "設定しました。IDとパスワードでログインしてください。", status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_user
    @user = SetupLink.find_user(params[:token])
    render :invalid, status: :not_found unless @user
  end
end
