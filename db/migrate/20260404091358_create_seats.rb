class CreateSeats < ActiveRecord::Migration[8.1]
  def change
    create_table :seats do |t|
      t.references :section, null: false, foreign_key: true
      t.string :row_label
      t.integer :seat_number
      t.boolean :is_accessible
      t.boolean :has_restricted_view
      t.string :notes

      t.timestamps
    end
  end
end
