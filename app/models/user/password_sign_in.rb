# Signing in with an ID and a password that the user chose.
module User::PasswordSignIn
  extend ActiveSupport::Concern

  MAX_FAILURES = 5
  LOCK_TIME = 15.minutes
  LOGIN_ID_FORMAT = /\A[a-z0-9][a-z0-9._-]{2,29}\z/
  MIN_PASSWORD_LENGTH = 10

  included do
    has_secure_password validations: false

    normalizes :login_id, with: ->(login_id) { login_id.strip.downcase }

    with_options if: :password_required? do
      validates :login_id, format: { with: LOGIN_ID_FORMAT }, uniqueness: true
      validates :password, length: { minimum: MIN_PASSWORD_LENGTH }, confirmation: true
      validate :password_fits_bcrypt, :password_differs_from_login_id
    end
  end

  class_methods do
    # Returns nil without saying whether the ID, the password or a lock was the
    # reason.
    def authenticate_with_password(login_id, password)
      user = find_by(login_id: login_id.to_s) if login_id.present?
      if user
        user.check_password(password.to_s)
      else
        # Take as long as for an existing ID.
        BCrypt::Password.new(dummy_digest).is_password?(password.to_s)
        nil
      end
    end

    private

    def dummy_digest
      @dummy_digest ||= new(password: SecureRandom.hex).password_digest
    end
  end

  # The row lock makes simultaneous guesses count one after another.
  def check_password(candidate)
    with_lock do
      correct = authenticate(candidate).present?
      next if locked_until&.future?

      if correct
        update_columns(failed_sign_ins: 0, locked_until: nil)
        self
      else
        failures = failed_sign_ins + 1
        locked = failures >= MAX_FAILURES
        update_columns(failed_sign_ins: locked ? 0 : failures, locked_until: (LOCK_TIME.from_now if locked))
        nil
      end
    end
  end

  # Every other device has to sign in again.
  def set_password(login_id:, password:, password_confirmation:, keep_session: nil)
    assign_attributes(login_id:, password: password.to_s, password_confirmation: password_confirmation.to_s,
                      password_set_at: Time.current, failed_sign_ins: 0, locked_until: nil)
    transaction do
      save.tap { |saved| sessions.where.not(id: keep_session).delete_all if saved }
    end
  rescue ActiveRecord::RecordNotUnique
    errors.add(:login_id, :taken)
    false
  end

  private

  def password_required? = !password.nil?

  def password_fits_bcrypt
    errors.add(:password, :too_long_in_bytes) if password.bytesize > ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED
  end

  def password_differs_from_login_id
    errors.add(:password, :same_as_login_id) if password.downcase == login_id
  end
end
