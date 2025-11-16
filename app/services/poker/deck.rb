module Poker
  class Deck
    RANKS = %w[2 3 4 5 6 7 8 9 T J Q K A].freeze
    SUITS = %w[H D C S].freeze # Hearts, Diamonds, Clubs, Spades

    def self.build
      RANKS.product(SUITS).map { |rank, suit| "#{rank}#{suit}" }.shuffle
    end
  end
end
