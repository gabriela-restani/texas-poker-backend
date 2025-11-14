class CreateGames < ActiveRecord::Migration[7.2]
  def change
    create_table :games do |t|
      t.references :room, null: false, foreign_key: true
      t.jsonb :state
      t.string :status
      t.integer :pot, default: 0

      t.timestamps
    end
  end
end
