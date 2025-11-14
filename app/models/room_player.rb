class RoomPlayer < ApplicationRecord
  belongs_to :room
  belongs_to :player

  validates :player_id, uniqueness: { scope: :room_id }
end
