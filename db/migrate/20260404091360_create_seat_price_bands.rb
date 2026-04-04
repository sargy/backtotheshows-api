class CreateSeatPriceBands < ActiveRecord::Migration[8.1]
  def change
    create_table :seat_price_bands do |t|
      t.references :seat, null: false, foreign_key: true
      t.references :performance, null: false, foreign_key: true
      t.references :price_band, null: false, foreign_key: true

      t.timestamps
    end
    
    add_index :seat_price_bands, [:seat_id, :performance_id], unique: true
end
end
