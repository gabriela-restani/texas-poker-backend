class CreateGameHistories < ActiveRecord::Migration[7.2]
  def change
    create_table :game_histories do |t|
      t.references :room, null: false, foreign_key: true
      t.integer :winner_player_id
      t.string :hand
      t.integer :pot

      t.timestamps
    end
  end
end
