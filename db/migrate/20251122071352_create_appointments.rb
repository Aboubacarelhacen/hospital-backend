class CreateAppointments < ActiveRecord::Migration[7.2]
  def change
    create_table :appointments, id: :uuid do |t|
      t.references :patient, null: false, foreign_key: true, type: :uuid
      t.references :doctor, null: false, foreign_key: true, type: :uuid
      t.datetime :scheduled_at, null: false
      t.string :status, null: false, default: 'PENDING'
      t.text :notes

      t.timestamps
    end
    add_index :appointments, [:doctor_id, :scheduled_at]
    add_index :appointments, [:patient_id, :scheduled_at]
  end
end
