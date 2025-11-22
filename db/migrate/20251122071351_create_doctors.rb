class CreateDoctors < ActiveRecord::Migration[7.2]
  def change
    create_table :doctors, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.references :specialty, null: false, foreign_key: true, type: :uuid
      t.text :bio
      t.string :room_number

      t.timestamps
    end
  end
end
