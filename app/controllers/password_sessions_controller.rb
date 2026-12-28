class PasswordSessionsController < ApplicationController
  layout "signin"

  allow_unauthenticated_access

  def create
    user = User.authenticate_with_password(params[:login_id].to_s, params[:password].to_s)
    if user&.allowed?
      redirect_to start_session_for(user), status: :see_other
    else
      @error = "IDまたはパスワードが違います。5回続けて間違えると、15分間ログインできません。"
      render "sessions/new", status: :unprocessable_content
    end
  end
end
