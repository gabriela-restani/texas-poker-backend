class PlayersController < ApplicationController
  # POST /players
  # Cria um novo jogador
  # Params: { name: "Alice", chips: 1000 } ou { name: "Bob" }
  def create
    # Verifica se já existe um jogador com esse nome
    if Player.exists?(name: player_params[:name])
      render json: { error: "Já existe um jogador com esse nome, digite outro" }, status: :unprocessable_entity
      return
    end

    player = Player.new(player_params)
    
    if player.save
      render json: {
        id: player.id,
        name: player.name,
        chips: player.chips
      }, status: :created
    else
      render json: { errors: player.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /players/:id
  # Remove um jogador
  def destroy
    player = Player.find(params[:id])
    
    if player.rooms.any?
      render json: { error: "Jogador está em uma sala, remova-o primeiro" }, status: :unprocessable_entity
      return
    end

    player.destroy
    render json: { message: "Jogador removido" }
  end

  private

  def player_params
    params.require(:player).permit(:name, :chips)
  end
end
