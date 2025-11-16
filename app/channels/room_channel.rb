# Canal WebSocket para uma sala de poker
# Permite comunicação em tempo real entre jogadores
class RoomChannel < ApplicationCable::Channel
  # Cliente se conecta à sala
  # Ex: { channel: "RoomChannel", room_id: 1, player_id: 5 }
  def subscribed
    room = Room.find(params[:room_id])
    player = Player.find(params[:player_id])
    
    # Verifica se o jogador está na sala
    unless room.players.include?(player)
      reject
      return
    end

    # Conecta o cliente ao canal da sala
    stream_for room
    
    # Notifica todos que o jogador conectou
    broadcast_to room, {
      type: "player_connected",
      player_id: player.id,
      player_name: player.name,
      timestamp: Time.current
    }
  end

  # Cliente se desconecta
  def unsubscribed
    room = Room.find_by(id: params[:room_id])
    player = Player.find_by(id: params[:player_id])
    
    return unless room && player

    # Notifica todos que o jogador desconectou
    broadcast_to room, {
      type: "player_disconnected",
      player_id: player.id,
      player_name: player.name,
      timestamp: Time.current
    }
  end

  # Jogador envia uma ação (call, fold, raise, etc)
  # Ex: { action: "call" } ou { action: "raise", amount: 50 }
  def player_action(data)
    room = Room.find(params[:room_id])
    player_id = params[:player_id]
    game = room.game
    
    return unless game

    engine = Poker::GameEngine.new(game)
    result = engine.apply_action(
      player_id: player_id.to_i,
      action: data["action"],
      amount: data["amount"]
    )

    if result[:error]
      # Envia erro só para quem tentou a ação
      transmit({
        type: "action_error",
        error: result[:error]
      })
    else
      # Envia atualização para todos os jogadores
      broadcast_game_state(room, engine, "player_action", {
        player_id: player_id,
        action: data["action"],
        amount: data["amount"]
      })
    end
  end

  def next_phase(data)
    room = Room.find(params[:room_id])
    game = room.game
    
    return unless game

    engine = Poker::GameEngine.new(game)
    result = engine.next_phase

    if result[:error]
      transmit({
        type: "phase_error",
        error: result[:error]
      })
    else
      broadcast_game_state(room, engine, "phase_changed", result)
    end
  end

  private

  # Cada jogador recebe uma versão personalizada (só vê suas próprias cartas)
  def broadcast_game_state(room, engine, event_type, extra_data = {})
    room.players.each do |player|
      state = engine.state_for_player(player.id)
      
      RoomChannel.broadcast_to room, {
        type: event_type,
        state: state,
        data: extra_data,
        timestamp: Time.current
      }
    end
  end
end
