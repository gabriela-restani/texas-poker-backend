class Room < ApplicationRecord
  has_many :room_players, dependent: :destroy
  has_many :players, through: :room_players
  has_one :game, dependent: :destroy

  validates :name, presence: true
  validates :max_players, presence: true, numericality: { greater_than: 1, less_than_or_equal_to: 10 }
end
