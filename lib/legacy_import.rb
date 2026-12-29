require "pg"

# Copies users, menus, records and visit notes from the database of the earlier
# TypeScript version. That database is only read. Everything is written in one
# transaction, so a failure leaves nothing half done.
#
# Users are matched by GitHub account, or by `accounts`, which maps a legacy
# GitHub user number to the ID of someone who signs in with a password. Someone who already keeps records here is
# skipped unless `overwrite` is set, which replaces their data.
class LegacyImport
  DEFAULT_MENUS_KEY = "default_menus_initialized_v1"

  Result = Data.define(:label, :status, :menus, :records)

  def initialize(url, overwrite: false, accounts: {})
    @url = url
    @accounts = accounts
    @overwrite = overwrite
  end

  def call
    read_legacy do |legacy|
      @legacy = legacy
      User.transaction { legacy_users.map { |row| import_user(row) } }
    end
  end

  private

  def read_legacy
    # Prisma puts `schema` in the URL, which libpq does not know.
    uri = URI(@url)
    query = URI.decode_www_form(uri.query.to_s).to_h
    schema = query.delete("schema") || "public"
    uri.query = query.any? ? URI.encode_www_form(query.slice("sslmode", "channel_binding", "options")) : nil

    connection = PG.connect(uri.to_s)
    connection.exec("BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY")
    connection.exec("SET LOCAL search_path TO #{connection.quote_ident(schema)}")
    # Timestamps come back with an explicit offset.
    connection.exec("SET LOCAL TimeZone TO 'UTC'")
    yield connection
  ensure
    connection&.close
  end

  def legacy_users
    @legacy.exec(<<~SQL).to_a
      SELECT users.id, users.name, accounts.provider_account_id AS github_uid
      FROM users JOIN accounts ON accounts.user_id = users.id AND accounts.provider = 'github'
      ORDER BY users.id
    SQL
  end

  def import_user(row)
    login_id = @accounts[row["github_uid"]]
    user = login_id ? User.find_by!(login_id:) : User.find_or_initialize_by(github_uid: row["github_uid"])
    label = [ row["name"].presence, "GitHub ##{row["github_uid"]}", login_id ].compact.join(" / ")
    if user.persisted? && in_use?(user) && !@overwrite
      return Result.new(label:, status: :skipped, menus: 0, records: 0)
    end

    user.name ||= row["name"]
    user.visit_note = meta(row["id"], "visit_note").to_s
    user.save!
    user.daily_records.delete_all
    user.rehab_menus.delete_all
    menu_ids = import_menus(user, row["id"])
    records = import_records(user, row["id"], menu_ids)
    Result.new(label:, status: :imported, menus: user.rehab_menus.count, records:)
  end

  def in_use?(user)
    menus = user.rehab_menus.order(:id).map { |menu| menu.attributes.symbolize_keys.slice(:name, :description, :intensity, :duration) }
    user.daily_records.exists? || user.visit_note.present? || menus != RehabMenu::DEFAULTS
  end

  # Returns the new id of each legacy menu id.
  def import_menus(user, legacy_id)
    rows = select("SELECT id, name, description, intensity, duration, created_at FROM rehab_menus WHERE user_id = $1 ORDER BY id", legacy_id)
    if rows.empty? && meta(legacy_id, DEFAULT_MENUS_KEY).nil?
      user.rehab_menus.create!(RehabMenu::DEFAULTS)
      return {}
    end

    rows.to_h do |row|
      menu = user.rehab_menus.new(row.slice("name", "description", "intensity", "duration", "created_at"))
      # Lengths were only checked in the browser, so take the text as it is.
      menu.save!(validate: false)
      [ row["id"].to_i, menu.id ]
    end
  end

  def import_records(user, legacy_id, menu_ids)
    rows = select(<<~SQL, legacy_id)
      SELECT date, array_to_json(task_ids) AS task_ids, array_to_json(completed_ids) AS completed_ids, note, condition, mood,
             sleep_hours, dizziness, is_appointment, has_health_record, updated_at
      FROM daily_records WHERE user_id = $1 ORDER BY date
    SQL
    rows.each do |row|
      user.daily_records.create!(
        row.merge(
          "task_ids" => translate(row["task_ids"], menu_ids),
          "completed_ids" => translate(row["completed_ids"], menu_ids),
          "created_at" => row["updated_at"]
        )
      )
    end
    rows.size
  end

  # Menus deleted in the old app have no new id. 0 stands for them: it matches
  # no menu, and the calendar still shows that there was training that day.
  def translate(json, menu_ids)
    JSON.parse(json || "[]").map { |id| menu_ids.fetch(id, 0) }.uniq
  end

  def meta(legacy_id, key)
    @legacy.exec_params("SELECT value FROM app_meta WHERE user_id = $1 AND key = $2", [ legacy_id, key ]).first&.fetch("value")
  end

  def select(sql, legacy_id)
    @legacy.exec_params(sql, [ legacy_id ]).to_a
  end
end
