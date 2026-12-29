class AddPasswordSignIn < ActiveRecord::Migration[8.1]
  def change
    change_column_null :users, :github_uid, true
    change_table :users, bulk: true do |t|
      t.string :login_id
      t.string :password_digest
      t.datetime :password_set_at
      t.string :invitation_id
      t.integer :failed_sign_ins, null: false, default: 0
      t.datetime :locked_until
      t.index :login_id, unique: true
      t.index :invitation_id, unique: true
    end
  end
end
