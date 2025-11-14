class Game < ApplicationRecord
  belongs_to :room

  enum status: {
    waiting: "waiting",
    running: "running",
    finished: "finished"
  }

  serialize :state, coder: JSON
end
