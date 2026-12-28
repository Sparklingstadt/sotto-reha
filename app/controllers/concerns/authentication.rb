module Authentication
  extend ActiveSupport::Concern

  COOKIE = :sotto_reha_session

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  def current_user = Current.user

  def require_authentication
    resume_session || request_authentication
  end

  def resume_session
    Current.session ||= Session.active.find_by(id: cookies.signed[COOKIE]) if cookies.signed[COOKIE]
    return unless Current.session

    if Current.session.refresh_due?
      Current.session.touch
      write_session_cookie(Current.session)
    end
    Current.session
  end

  def request_authentication
    return head(:unauthorized) if request.format.json?

    # Never taken from a parameter, so it always stays on this site.
    session[:return_to] = request.get? || request.head? ? request.fullpath : url_from(request.referer)
    redirect_to signin_path, status: :see_other
  end

  def start_session_for(user)
    return_to = session[:return_to]
    reset_session
    Session.where(user:).where.not(id: Session.active).delete_all
    Current.session = user.sessions.create!
    write_session_cookie(Current.session)
    return_to || calendar_path
  end

  def write_session_cookie(record)
    cookies.signed[COOKIE] = { value: record.id, expires: Session::LIFETIME, httponly: true, same_site: :lax }
  end

  def end_session
    Current.session&.destroy
    Current.session = nil
    cookies.delete(COOKIE)
    reset_session
  end
end
