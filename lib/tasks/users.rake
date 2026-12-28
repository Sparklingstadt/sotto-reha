namespace :users do
  link = lambda do |token|
    site = ENV["SITE_URL"].presence&.chomp("/") || "http://localhost:3000"
    puts "#{site}/setup?#{{ token: }.to_query}"
    puts "このリンクは24時間以内に1回だけ使えます。"
  end

  desc "Print a link with which a new user chooses an ID and password (NAME is optional)"
  task(invite: :environment) { link.call(SetupLink.invitation_token(name: ENV["NAME"].presence)) }

  desc "Print a link with which the user LOGIN_ID chooses a new password"
  task(reset: :environment) { link.call(SetupLink.reset_token(ENV["LOGIN_ID"].presence || abort("LOGIN_ID を設定してください"))) }
end
