class CreatePatients < ActiveRecord::Migration[7.2]
  def change
    create_table :patients, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string :phone, null: false
      t.date :date_of_birth, null: false
      t.string :gender
      t.string :national_id

      t.timestamps
    end
    add_index :patients, :national_id, unique: true, where: "national_id IS NOT NULL"
  end
end
