# Only the GitHub accounts listed in AUTH_ALLOWED_GITHUB_LOGIN may sign in.
module GithubAllowlist
  def self.include?(login, allowed_logins = ENV["AUTH_ALLOWED_GITHUB_LOGIN"])
    login = normalize(login)
    login.present? && allowed_logins.to_s.split(",").map { |entry| normalize(entry) }.include?(login)
  end

  def self.normalize(login)
    login.to_s.strip.downcase
  end
  private_class_method :normalize
end
