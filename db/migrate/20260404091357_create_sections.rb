class CreateSections < ActiveRecord::Migration[8.1]
  def change
    create_table :sections do |t|
      t.references :venue, null: false, foreign_key: true
      t.string :name
      t.string :section_type
      t.integer :display_order

      t.timestamps
    end
  end
end
