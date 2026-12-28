require "test_helper"

class GithubAllowlistTest < ActiveSupport::TestCase
  test "accepts listed logins in any case" do
    assert GithubAllowlist.include?("Owner", "owner")
    assert GithubAllowlist.include?("second", "owner, SECOND ,")
  end

  test "rejects everyone else" do
    assert_not GithubAllowlist.include?("someone", "owner")
    assert_not GithubAllowlist.include?("own", "owner")
    assert_not GithubAllowlist.include?("owner", nil)
    assert_not GithubAllowlist.include?("", ",")
    assert_not GithubAllowlist.include?(nil, "")
  end
end
