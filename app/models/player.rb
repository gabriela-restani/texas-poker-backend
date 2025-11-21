class Player < ApplicationRecord
  has_many :room_players, dependent: :destroy
  has_many :rooms, through: :room_players

  validates :name, presence: true, uniqueness: true
end
