module Poker
  # Gerencia apostas e o pot em um jogo de poker
  class BettingManager
    def initialize(state)
      @state = state
    end

    # Processa uma ação de fold
    def fold(player_id)
      player = find_player(player_id)
      return { error: "Jogador não encontrado" } unless player
      return { error: "Jogador já desistiu" } if player["folded"]

      player["folded"] = true
      
      return { success: true, action: "fold" } unless @state["players"]
      
      active_players = @state["players"].reject { |player| player["folded"] }
      if active_players.length == 1
        @state["winner_id"] = active_players.first["id"]
        @state["phase"] = "showdown"
      end

      { success: true, action: "fold" }
    end

    # Processa uma ação de check
    def check(player_id)
      player = find_player(player_id)
      return { error: "Jogador não encontrado" } unless player
      return { error: "Jogador já desistiu" } if player["folded"]

      # Só pode dar check se não houver aposta a cobrir
      if player["current_bet"] < @state["current_bet"]
        return { error: "Você precisa cobrir a aposta ou desistir" }
      end

      { success: true, action: "check" }
    end

    # Processa uma ação de call (cobrir aposta)
    def call(player_id)
      player = find_player(player_id)
      return { error: "Jogador não encontrado" } unless player
      return { error: "Jogador já desistiu" } if player["folded"]

      amount_to_call = @state["current_bet"] - player["current_bet"]
      
      if amount_to_call == 0
        return { error: "Não há aposta para cobrir, use check" }
      end

      if player["chips"] < amount_to_call
        # All-in forçado
        amount_to_call = player["chips"]
      end

      player["chips"] -= amount_to_call
      player["current_bet"] += amount_to_call
      @state["pot"] += amount_to_call

      { success: true, action: "call", amount: amount_to_call }
    end

    # Processa uma ação de raise (aumentar aposta)
    def raise_bet(player_id, raise_amount)
      player = find_player(player_id)
      return { error: "Jogador não encontrado" } unless player
      return { error: "Jogador já desistiu" } if player["folded"]
      return { error: "Valor de raise inválido" } if raise_amount <= 0

      # Precisa cobrir a aposta atual + o raise
      amount_to_call = @state["current_bet"] - player["current_bet"]
      total_amount = amount_to_call + raise_amount

      if player["chips"] < total_amount
        return { error: "Fichas insuficientes" }
      end

      # O raise mínimo geralmente é o dobro da big blind ou o último raise
      min_raise = @state["min_raise"] || @state["big_blind"] || 10
      
      if raise_amount < min_raise && player["chips"] > total_amount
        return { error: "Raise mínimo é #{min_raise}" }
      end

      player["chips"] -= total_amount
      player["current_bet"] += total_amount
      @state["current_bet"] += raise_amount
      @state["pot"] += total_amount
      @state["min_raise"] = raise_amount
      @state["last_raiser_id"] = player_id

      { success: true, action: "raise", amount: total_amount, new_bet: @state["current_bet"] }
    end

    # Processa uma ação de bet (primeira aposta da rodada)
    def bet(player_id, amount)
      player = find_player(player_id)
      return { error: "Jogador não encontrado" } unless player
      return { error: "Jogador já desistiu" } if player["folded"]
      return { error: "Já existe uma aposta, use raise" } if @state["current_bet"] > 0

      if player["chips"] < amount
        return { error: "Fichas insuficientes" }
      end

      min_bet = @state["big_blind"] || 10
      if amount < min_bet && player["chips"] > amount
        return { error: "Aposta mínima é #{min_bet}" }
      end

      player["chips"] -= amount
      player["current_bet"] = amount
      @state["current_bet"] = amount
      @state["pot"] += amount
      @state["min_raise"] = amount
      @state["last_raiser_id"] = player_id

      { success: true, action: "bet", amount: amount }
    end

    # Verifica se a rodada de apostas terminou
    def betting_round_complete?
      return false unless @state["players"]
      
      active_players = @state["players"].reject { |p| p["folded"] }
      
      # Se só tem 1 jogador ativo, terminou
      return true if active_players.length <= 1

      # Todos os jogadores ativos precisam ter apostado o mesmo valor
      # E todos tiveram a chance de agir
      all_bets_equal = active_players.all? { |p| p["current_bet"] == @state["current_bet"] || p["chips"] == 0 }
      
      # Verifica se todos os jogadores ativos agiram
      active_player_ids = active_players.map { |player| player["id"] }
      players_acted = @state["players_acted"] || []
      everyone_acted = active_player_ids.all? { |player_id| players_acted.include?(player_id) }

      all_bets_equal && everyone_acted
    end

    # Reseta as apostas para a próxima rodada
    def reset_for_next_round
      return unless @state["players"]
      
      @state["players"].each do |player|
        player["current_bet"] = 0
      end
      @state["current_bet"] = 0
      @state["min_raise"] = @state["big_blind"] || 10
      @state["last_raiser_id"] = nil
      @state["players_acted"] = []
    end

    # Marca que um jogador agiu
    def mark_player_acted(player_id)
      @state["players_acted"] ||= []
      @state["players_acted"] << player_id unless @state["players_acted"].include?(player_id)
    end

    private

    def find_player(player_id)
      return nil unless @state["players"]
      @state["players"].find { |p| p["id"] == player_id }
    end
  end
end
