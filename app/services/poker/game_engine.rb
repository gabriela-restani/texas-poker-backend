module Poker
  class GameEngine
    PHASES = %w[pre_flop flop turn river showdown].freeze
    SMALL_BLIND = 5
    BIG_BLIND = 10

    def initialize(game)
      @game = game
      @state = game.state || {}
      @betting_manager = BettingManager.new(@state)
    end

    # Inicia um novo jogo
    def start(players)
      return { error: "Mínimo 2 jogadores necessários" } if players.length < 2
      
      deck = Deck.build

      player_states = distribute_cards(players, deck) 

      # Define os botões (dealer, small blind, big blind)
      dealer_index = 0
      small_blind_index = (dealer_index + 1) % players.length
      big_blind_index = (dealer_index + 2) % players.length

      @state = {
        "phase" => "pre_flop",
        "deck" => deck,
        "players" => player_states,
        "community_cards" => [],
        "pot" => 0,
        "current_bet" => BIG_BLIND,
        "min_raise" => BIG_BLIND,
        "small_blind" => SMALL_BLIND,
        "big_blind" => BIG_BLIND,
        "dealer_idx" => dealer_index,
        "small_blind_idx" => small_blind_index,
        "big_blind_idx" => big_blind_index,
        "players_acted" => []
      }

      @betting_manager = BettingManager.new(@state)

      # Coloca os blinds
      post_blinds(small_blind_index, big_blind_index)
      
      # O primeiro a agir é depois do big blind
      @state["current_turn_player_id"] = player_states[(big_blind_index + 1) % players.length]["id"]

      persist!
      { success: true }
    end

    def next_phase
      return { error: "Rodada de apostas não completa" } unless @betting_manager.betting_round_complete?

      @betting_manager.reset_for_next_round

      case @state["phase"]
      when "pre_flop"
        deal_flop
        @state["phase"] = "flop"
      when "flop"
        deal_turn
        @state["phase"] = "turn"
      when "turn"
        deal_river
        @state["phase"] = "river"
      when "river"
        @state["phase"] = "showdown"
        persist!
        return { phase: "showdown" }
      when "showdown"
        return determine_winner
      end

      # Próximo a agir é depois do dealer (small blind)
      advance_to_first_active_player_after_dealer
      persist!
    end

    # Aplica uma ação de um jogador
    def apply_action(player_id:, action:, amount: nil)
      return { error: "Não é sua vez, é a de #{@state["current_turn_player_id"]}" } unless @state["current_turn_player_id"] == player_id
      return { error: "Jogo já terminou" } if @state["phase"] == "finished"

      result = case action
      when "fold"
        @betting_manager.fold(player_id)
      when "check"
        @betting_manager.check(player_id)
      when "call"
        @betting_manager.call(player_id)
      when "raise"
        @betting_manager.raise_bet(player_id, amount.to_i)
      when "bet"
        @betting_manager.bet(player_id, amount.to_i)
      else
        { error: "Ação inválida: #{action}" }
      end

      return result if result[:error]

      @betting_manager.mark_player_acted(player_id)

      # Se alguém ganhou por fold, termina
      if @state["winner_id"]
        return determine_winner
      end

      # Verifica se a rodada de apostas terminou
      if @betting_manager.betting_round_complete?
        return next_phase
      end

      # Avança para o próximo jogador (já pula os que deram fold)
      advance_turn
      
      persist!
    end

    # Determina o vencedor no showdown
    def determine_winner
      return { error: "Estado do jogo inválido" } unless @state["players"]
      
      active_players = @state["players"].reject { |p| p["folded"] }

      # Se só tem 1 jogador, ele vence
      if active_players.length == 1
        winner = active_players.first
        winner["chips"] += @state["pot"]
        
        # Atualizar as fichas do jogador no banco de dados
        Player.find(winner["id"]).update!(chips: winner["chips"])
        
        @state["phase"] = "finished"
        @state["winner_data"] = {
          winner_id: winner["id"],
          winner_name: winner["name"],
          pot: @state["pot"],
          winning_hand: "Todos desistiram"
        }
        
        persist!
        
        return @state["winner_data"]
      end

      evaluated_hands = active_players.map do |player|
        hand = HandEvaluator.evaluate(player["cards"], @state["community_cards"])
        {
          player: player,
          hand: hand
        }
      end

      best_hand = evaluated_hands.max_by { |eh| [eh[:hand][:rank_value], eh[:hand][:tie_breaker]] }
      
      winners = evaluated_hands.select do |eh|
        HandEvaluator.compare(eh[:hand], best_hand[:hand]) == 0
      end

      # Divide o pot entre os vencedores
      pot_share = @state["pot"] / winners.length
      
      winners.each do |w|
        w[:player]["chips"] += pot_share
      end

      @state["phase"] = "finished"
      
      update_players_chips
      
      @state["winner_data"] = {
        winners: winners.map { |w| {
          id: w[:player]["id"],
          name: w[:player]["name"],
          hand: w[:hand][:name],
          hand_cards: w[:hand][:cards],
          cards: w[:player]["cards"],
          amount_won: pot_share
        }},
        pot: @state["pot"],
        community_cards: @state["community_cards"]
      }

      persist!
      @state["winner_data"]
    end

    # Retorna o estado atual visível para um jogador específico
    def state_for_player(player_id)
      player = @state["players"].find { |p| p["id"] == player_id }
      
      # Completa community_cards com "XX" até ter 5 cartas
      community_cards = @state["community_cards"].dup
      (5 - community_cards.length).times { community_cards << "XX" }
      
      {
        phase: @state["phase"],
        pot: @state["pot"],
        current_bet: @state["current_bet"],
        current_turn_player_id: @state["current_turn_player_id"],
        community_cards: community_cards,
        your_cards: player&.dig("cards"),
        your_chips: player&.dig("chips"),
        your_current_bet: player&.dig("current_bet"),
        betting_round_complete: @betting_manager.betting_round_complete?,
        winner_data: @state["phase"] == "finished" ? @state["winner_data"] : nil,
        players: @state["players"].map do |p|
          {
            id: p["id"],
            name: p["name"],
            chips: p["chips"],
            current_bet: p["current_bet"],
            folded: p["folded"],
            # Só mostra cartas no showdown ou se for o próprio jogador
            cards: (@state["phase"] == "showdown" || p["id"] == player_id) ? p["cards"] : ["XX", "XX"]
          }
        end
      }
    end

    private

    # Coloca os blinds no início do jogo
    def post_blinds(small_blind_idx, big_blind_idx)
      small_blind_player = @state["players"][small_blind_idx]
      big_blind_player = @state["players"][big_blind_idx]

      # Small blind
      small_amount = [SMALL_BLIND, small_blind_player["chips"]].min
      small_blind_player["chips"] -= small_amount
      small_blind_player["current_bet"] = small_amount
      @state["pot"] += small_amount

      # Big blind
      big_amount = [BIG_BLIND, big_blind_player["chips"]].min
      big_blind_player["chips"] -= big_amount
      big_blind_player["current_bet"] = big_amount
      @state["pot"] += big_amount
    end

    def persist!
      @game.update!(state: @state, status: "running", pot: @state["pot"])
      @state
    end

    def deal_flop
      deck = @state["deck"]
      deck.shift # Queima uma carta
      @state["community_cards"] += deck.shift(3)
    end

    def deal_turn
      deck = @state["deck"]
      deck.shift # Queima uma carta
      @state["community_cards"] << deck.shift
    end

    def deal_river
      deck = @state["deck"]
      deck.shift # Queima uma carta
      @state["community_cards"] << deck.shift
    end

    def advance_turn
      return unless @state["players"]
      
      active_players = @state["players"].reject { |p| p["folded"] }
      return if active_players.length <= 1

      ids = active_players.map { |p| p["id"] }
      current_idx = ids.index(@state["current_turn_player_id"])
      
      # Se o jogador atual não está na lista (ex: deu fold), começa do primeiro ativo
      if current_idx.nil?
        @state["current_turn_player_id"] = ids.first
      else
        next_idx = (current_idx + 1) % ids.length
        @state["current_turn_player_id"] = ids[next_idx]
      end
    end

    def advance_to_first_active_player_after_dealer
      return unless @state["players"]
      
      active_players = @state["players"].reject { |p| p["folded"] }
      dealer_idx = @state["dealer_idx"]
      
      # Começa depois do dealer
      next_idx = (dealer_idx + 1) % @state["players"].length
      
      # Encontra o próximo jogador ativo
      loop do
        player = @state["players"][next_idx]
        unless player["folded"]
          @state["current_turn_player_id"] = player["id"]
          break
        end
        next_idx = (next_idx + 1) % @state["players"].length
      end
    end

    def update_players_chips
      @state["players"].each do |player|
        Player.find(player["id"]).update!(chips: player["chips"])
      end
    end

    def distribute_cards(players, deck)
      players.map do |player|
        {
          "id" => player.id,
          "name" => player.name,
          "chips" => player.chips,
          "cards" => [deck.shift, deck.shift],
          "folded" => false,
          "current_bet" => 0
        }
      end
    end
  end
end
