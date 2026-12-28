namespace :legacy do
  desc "Copy data from the earlier app. Set LEGACY_DATABASE_URL; OVERWRITE=1 replaces data that users already have here; ACCOUNTS=\"<GitHub user number>:<ID>,...\" picks password users"
  task import: :environment do
    url = ENV["LEGACY_DATABASE_URL"].presence or abort "LEGACY_DATABASE_URL を設定してください"
    accounts = ENV["ACCOUNTS"].to_s.split(",").to_h { |pair| pair.strip.split(":", 2) }
    results = LegacyImport.new(url, overwrite: ENV["OVERWRITE"] == "1", accounts:).call
    abort "移行元にGitHubログインのユーザーが見つかりません" if results.empty?

    results.each do |result|
      if result.status == :imported
        puts "移行しました: #{result.label}（メニュー #{result.menus}件、記録 #{result.records}件）"
      else
        puts "スキップしました: #{result.label}（すでに記録があります。置き換えるには OVERWRITE=1 を付けてください）"
      end
    end
  end
end
