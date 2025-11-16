class RoomsController < ApplicationController
  wrap_parameters format: []

  # GET /rooms
  # Lista todas as salas
  def index
    rooms = Room.includes(:players).all
    
    render json: rooms.map { |room|
      {
        id: room.id,
        name: room.name,
        max_players: room.max_players,
        current_players: room.players.count,
        players: room.players.map { |player| { id: player.id, name: player.name } },
        has_game: room.game.present?,
        game_status: room.game&.status
      }
    }
  end

  # POST /rooms
  # Cria uma nova sala
  # Params: { name: "Mesa VIP", max_players: 6 }
  def create
    room = Room.new(room_params)
    
    if room.save
      render json: {
        id: room.id,
        name: room.name,
        max_players: room.max_players
      }, status: :created
    else
      render json: { errors: room.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # POST /rooms/:id/join
  # Jogador entra na sala
  # Params: { player_id: 1 }
  def join
    room = Room.find(params[:id])
    player = Player.find(params[:player_id])

    if room.players.count >= room.max_players
      render json: { error: "Sala cheia" }, status: :unprocessable_entity
      return
    end

    if room.players.include?(player)
      render json: { error: "Jogador já está na sala" }, status: :unprocessable_entity
      return
    end

    room.players << player

    # Notifica todos via WebSocket
    RoomChannel.broadcast_to room, {
      type: "player_joined",
      player: { id: player.id, name: player.name },
      current_players: room.players.count
    }

    render json: {
      message: "Jogador entrou na sala",
      room_id: room.id,
      player_id: player.id
    }
  end

  # POST /rooms/:id/leave
  # Jogador sai da sala
  # Params: { player_id: 1 }
  def leave
    room = Room.find(params[:id])
    player = Player.find(params[:player_id])

    unless room.players.include?(player)
      render json: { error: "Jogador não está na sala" }, status: :unprocessable_entity
      return
    end

    room.players.delete(player)

    # Notifica todos via WebSocket
    RoomChannel.broadcast_to room, {
      type: "player_left",
      player: { id: player.id, name: player.name },
      current_players: room.players.count
    }

    render json: { message: "Jogador saiu da sala" }
  end

  # POST /rooms/:id/start
  # Inicia o jogo
  def start
    room = Room.find(params[:id])

    if room.players.count < 2
      render json: { error: "Mínimo 2 jogadores necessários" }, status: :unprocessable_entity
      return
    end

    if room.game.present?
      render json: { error: "Jogo já existe" }, status: :unprocessable_entity
      return
    end

    # Cria o jogo
    game = room.create_game!
    engine = Poker::GameEngine.new(game)
    
    result = engine.start(room.players)

    if result[:error]
      render json: { error: result[:error] }, status: :unprocessable_entity
      return
    end

    # Notifica todos os jogadores
    room.players.each do |player|
      state = engine.state_for_player(player.id)
      
      RoomChannel.broadcast_to room, {
        type: "game_started",
        state: state,
        message: "O jogo começou!"
      }
    end

    render json: { message: "Jogo iniciado", game_id: game.id }
  end

  # POST /rooms/:id/action
  # Jogador faz uma ação (call, fold, raise, bet, check)
  # Params: { player_id: 1, action: "call", amount: 50 }
  def player_action
    room = Room.find(params[:id])
    game = room.game

    unless game
      render json: { error: "Jogo não iniciado" }, status: :unprocessable_entity
      return
    end

    # Pegar o parâmetro 'action' que é filtrado pelo Rails
    # Usar request.request_parameters que tem os parâmetros do body antes do filtering
    action_param = request.request_parameters['action'] || request.request_parameters[:action]

    engine = Poker::GameEngine.new(game)
    result = engine.apply_action(
      player_id: params[:player_id].to_i,
      action: action_param,
      amount: params[:amount]
    )

    if result[:error]
      render json: { error: result[:error] }, status: :unprocessable_entity
      return
    end

    # Notifica todos via WebSocket
    room.players.each do |player|
      state = engine.state_for_player(player.id)
      
      RoomChannel.broadcast_to room, {
        type: "player_action",
        action: action_param,
        player_id: params[:player_id],
        amount: params[:amount],
        state: state
      }
    end

    render json: { success: true, result: result }
  end

  # POST /rooms/:id/next_phase
  # Avança para a próxima fase (flop, turn, river, showdown)
  def next_phase
    room = Room.find(params[:id])
    game = room.game

    unless game
      render json: { error: "Jogo não iniciado" }, status: :unprocessable_entity
      return
    end

    engine = Poker::GameEngine.new(game)
    result = engine.next_phase

    if result[:error]
      render json: { error: result[:error] }, status: :unprocessable_entity
      return
    end

    # Notifica todos via WebSocket
    room.players.each do |player|
      state = engine.state_for_player(player.id)
      
      RoomChannel.broadcast_to room, {
        type: "phase_changed",
        new_phase: state[:phase],
        state: state,
        result: result
      }
    end

    render json: { success: true, result: result }
  end

  # POST /rooms/:id/end
  # Encerra o jogo
  def end_game
    room = Room.find(params[:id])
    game = room.game

    unless game
      render json: { error: "Jogo não iniciado" }, status: :unprocessable_entity
      return
    end

    game.update!(status: "finished")

    # Notifica todos via WebSocket
    RoomChannel.broadcast_to room, {
      type: "game_ended",
      message: "Jogo encerrado"
    }

    render json: { message: "Jogo encerrado" }
  end

  # GET /rooms/:id/state
  # Consulta o estado atual do jogo para um jogador
  # Params: { player_id: 1 }
  def game_state
    room = Room.find(params[:id])
    game = room.game

    unless game
      render json: { error: "Jogo não iniciado" }, status: :unprocessable_entity
      return
    end

    player_id = params[:player_id]&.to_i

    if player_id.nil?
      # Retorna estado completo (sem filtrar cartas)
      render json: game.state
    else
      # Retorna estado personalizado para o jogador
      engine = Poker::GameEngine.new(game)
      state = engine.state_for_player(player_id)
      render json: state
    end
  end

  private

  def room_params
    params.require(:room).permit(:name, :max_players)
  end
end

