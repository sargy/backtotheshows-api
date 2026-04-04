class CreatePriceBands < ActiveRecord::Migration[8.1]
  def change
    create_table :price_bands do |t|
      t.references :performance, null: false, foreign_key: true
      t.string :name
      t.decimal :price
      t.string :currency

      t.timestamps
    end
  end
end
