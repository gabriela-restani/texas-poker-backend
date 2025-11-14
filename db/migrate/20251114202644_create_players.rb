class CreatePlayers < ActiveRecord::Migration[7.2]
  def change
    create_table :players do |t|
      t.string :name
      t.integer :chips, default: 1000

      t.timestamps
    end
  end
end
