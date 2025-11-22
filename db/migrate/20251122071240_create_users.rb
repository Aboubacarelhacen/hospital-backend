class CreateUsers < ActiveRecord::Migration[7.2]
  def change
    create_table :users, id: :uuid do |t|
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :full_name, null: false
      t.string :role, null: false, default: 'PATIENT'

      t.timestamps
    end
    add_index :users, :email, unique: true
  end
end
