class CreateShows < ActiveRecord::Migration[8.1]
  def change
    create_table :shows do |t|
      t.string :title
      t.text :description
      t.integer :duration_minutes
      t.string :age_guidance

      t.timestamps
    end
  end
end
