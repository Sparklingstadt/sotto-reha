require "test_helper"

class LegacyImportTest < ActiveSupport::TestCase
  # The importer uses its own connection, so the source has to be committed.
  self.use_transactional_tests = false

  setup do
    config = ActiveRecord::Base.connection_db_config.configuration_hash
    @source = PG.connect({ host: config[:host], port: config[:port], user: config[:username], password: config[:password], dbname: ActiveRecord::Base.connection.current_database }.compact)
    @source.exec(<<~SQL)
      DROP SCHEMA IF EXISTS legacy CASCADE;
      CREATE SCHEMA legacy;
      SET search_path TO legacy;
      CREATE TYPE "Intensity" AS ENUM ('light', 'standard', 'complex');
      CREATE TABLE users (id text PRIMARY KEY, name text, email text);
      CREATE TABLE accounts (id text PRIMARY KEY, user_id text, provider text, provider_account_id text);
      CREATE TABLE rehab_menus (id serial PRIMARY KEY, user_id text, name text, description text, intensity "Intensity", duration int, created_at timestamptz(3));
      CREATE TABLE daily_records (user_id text, date date, mode text, task_ids int[], completed_ids int[], note text, condition int, mood int,
        sleep_hours float8, dizziness int, is_appointment boolean, has_health_record boolean, updated_at timestamptz(3), PRIMARY KEY (user_id, date));
      CREATE TABLE app_meta (user_id text, key text, value text, PRIMARY KEY (user_id, key));

      INSERT INTO users VALUES ('u1', 'もとの名前', 'a@example.com'), ('u2', NULL, NULL);
      INSERT INTO accounts VALUES ('a1', 'u1', 'github', '100'), ('a2', 'u1', 'passkey', 'x');
      INSERT INTO rehab_menus VALUES (41, 'u1', '散歩', '歩く', 'standard', 15, '2026-08-01 00:00:00+00'), (42, 'u1', '深呼吸', '', 'light', 3, '2026-08-01 00:00:00+00');
      INSERT INTO daily_records VALUES
        ('u1', '2026-08-30', '', '{42,41,7}', '{41}', '日記', 4, 2, 6.5, 1, true, true, '2026-08-30 12:34:56+00'),
        ('u1', '2026-09-05', '', '{}', '{}', '', 3, 3, 0, 0, true, false, '2026-08-30 12:34:56+00');
      INSERT INTO app_meta VALUES ('u1', 'visit_note', '相談すること'), ('u1', 'default_menus_initialized_v1', '1');
    SQL
    host = config[:host] || ENV["PGHOST"] || "localhost"
    user = config[:username] || ENV["PGUSER"]
    password = config[:password] || ENV["PGPASSWORD"]
    @url = "postgresql://#{user}:#{password}@#{host}:#{config[:port] || 5432}/#{ActiveRecord::Base.connection.current_database}?schema=legacy"
  end

  teardown do
    @source.exec("DROP SCHEMA legacy CASCADE")
    @source.close
    User.destroy_all
  end

  test "copies menus, records and notes and translates menu ids" do
    result = LegacyImport.new(@url).call.sole
    assert_equal [ :imported, 2, 2 ], [ result.status, result.menus, result.records ]

    user = User.find_by!(github_uid: "100")
    walk, breath = user.rehab_menus.order(:id)
    record = user.daily_records.order(:date).first
    assert_equal "相談すること", user.visit_note
    assert_equal [ breath.id, walk.id, 0 ], record.task_ids
    assert_equal [ walk.id ], record.completed_ids
    assert_equal [ "日記", 4, 2, 6.5, 1, true, true ], record.attributes.values_at("note", "condition", "mood", "sleep_hours", "dizziness", "is_appointment", "has_health_record")
    assert_equal Time.utc(2026, 8, 30, 12, 34, 56), record.updated_at
  end

  test "keeps new records unless told to overwrite" do
    user = create_user
    create_record(user, "2026-10-01")

    assert_equal :skipped, LegacyImport.new(@url).call.sole.status
    assert_equal 9, user.rehab_menus.count
    assert_equal :imported, LegacyImport.new(@url, overwrite: true).call.sole.status
    assert_equal 2, user.daily_records.count
  end

  test "imports into a password user" do
    user = create_password_user

    assert_equal :imported, LegacyImport.new(@url, accounts: { "100" => "taro" }).call.sole.status
    assert_equal [ 2, "taro", 1 ], [ user.daily_records.count, user.reload.login_id, User.count ]
  end

  test "replaces the untouched data of a first sign-in" do
    user = create_user

    assert_equal :imported, LegacyImport.new(@url).call.sole.status
    assert_equal %w[散歩 深呼吸], user.rehab_menus.order(:id).pluck(:name)
  end
end
