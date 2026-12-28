require "test_helper"
require "capybara/cuprite"

# Icon-only buttons are found by the name a screen reader announces.
Capybara.enable_aria_label = true

Capybara.register_driver(:chromium) do |app|
  options = { window_size: [ 1280, 900 ], process_timeout: 30, timeout: 15, js_errors: true }
  options[:browser_path] = ENV["BROWSER_PATH"] if ENV["BROWSER_PATH"]
  # Containers and CI runners have no user namespace for Chromium's sandbox.
  options[:browser_options] = { "no-sandbox" => nil }
  Capybara::Cuprite::Driver.new(app, **options)
end

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :chromium
  parallelize(workers: 2)

  setup do
    Capybara.default_max_wait_time = 5
    mock_github
  end

  def sign_in
    visit "/signin"
    click_on "GitHubでログイン"
    assert_selector "h1", text: "リハビリカレンダー"
    User.find_by!(github_uid: "100")
  end
end
