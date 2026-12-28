class CreateSottoReha < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :github_uid, null: false, index: { unique: true }
      t.string :github_login
      t.string :name
      t.string :webauthn_id, null: false, index: { unique: true }
      t.text :visit_note, null: false, default: ""
      t.timestamps
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end

    create_table :passkeys do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :external_id, null: false, index: { unique: true }
      t.string :public_key, null: false
      t.bigint :sign_count, null: false, default: 0
      t.timestamps
    end

    create_enum :intensity, %w[light standard complex]

    create_table :rehab_menus do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :name, null: false
      t.string :description, null: false, default: ""
      t.enum :intensity, enum_type: :intensity, null: false
      t.integer :duration, null: false, default: 5
      t.timestamps

      t.index %i[user_id name], unique: true
      t.check_constraint "duration BETWEEN 1 AND 120", name: "rehab_menus_duration_check"
    end

    create_table :daily_records do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.date :date, null: false
      t.bigint :task_ids, array: true, null: false, default: []
      t.bigint :completed_ids, array: true, null: false, default: []
      t.text :note, null: false, default: ""
      t.integer :condition, null: false, default: 3
      t.integer :mood, null: false, default: 3
      t.float :sleep_hours, null: false, default: 0
      t.integer :dizziness, null: false, default: 0
      t.boolean :is_appointment, null: false, default: false
      t.boolean :has_health_record, null: false, default: false
      t.timestamps

      t.index %i[user_id date], unique: true
      t.check_constraint "condition BETWEEN 1 AND 5 AND mood BETWEEN 1 AND 5 AND " \
                         "sleep_hours BETWEEN 0 AND 24 AND dizziness BETWEEN 0 AND 3",
                         name: "daily_records_values_check"
    end
  end
end
