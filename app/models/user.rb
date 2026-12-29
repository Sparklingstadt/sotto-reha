class User < ApplicationRecord
  include PasswordSignIn

  VISIT_NOTE_LIMIT = 5000

  has_many :sessions, dependent: :delete_all
  has_many :passkeys, dependent: :delete_all
  has_many :rehab_menus, dependent: :delete_all
  has_many :daily_records, dependent: :delete_all

  normalizes :visit_note, with: ->(note) { note.gsub("\r\n", "\n").first(VISIT_NOTE_LIMIT) }

  before_validation(on: :create) { self.webauthn_id ||= WebAuthn.generate_user_id }

  # New users start with the default menus. They are never added again, so a
  # user may delete all of them.
  after_create { rehab_menus.create!(RehabMenu::DEFAULTS) }

  def self.sign_in_with_github(uid:, login:, name:)
    find_or_initialize_by(github_uid: uid.to_s).tap { |user| user.update!(github_login: login, name: name.presence) }
  end

  # Someone who signed in with GitHub stays bound to the allowlist, whichever
  # way they sign in. Others were invited.
  def allowed?
    github_login.blank? || GithubAllowlist.include?(github_login)
  end

  def label
    name.presence || login_id.presence || github_login.presence || "わ"
  end
end
