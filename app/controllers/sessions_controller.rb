class SessionsController < ApplicationController
  layout "signin"

  allow_unauthenticated_access

  def new
    redirect_to calendar_path if resume_session
  end

  def create
    auth = request.env["omniauth.auth"]
    login = auth.info.nickname
    return redirect_to signin_path(error: "denied") unless GithubAllowlist.include?(login)

    user = User.sign_in_with_github(uid: auth.uid, login:, name: auth.info.name)
    redirect_to start_session_for(user)
  end

  def failure
    redirect_to signin_path(error: "failed")
  end

  def destroy
    resume_session
    end_session
    redirect_to signin_path, status: :see_other
  end
end
