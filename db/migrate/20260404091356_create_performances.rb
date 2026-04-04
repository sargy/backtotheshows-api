class CreatePerformances < ActiveRecord::Migration[8.1]
  def change
    create_table :performances do |t|
      t.references :show, null: false, foreign_key: true
      t.references :venue, null: false, foreign_key: true
      t.datetime :performance_datetime
      t.datetime :doors_open_datetime
      t.string :status

      t.timestamps
    end
  end
end
