# Exemplos de Uso - Texas Hold'em Poker Engine

## 🎮 Exemplo 1: Jogo Completo Simples

```ruby
# 1. Criar jogadores
alice = Player.create!(name: "Alice", chips: 1000)
bob = Player.create!(name: "Bob", chips: 1000)
charlie = Player.create!(name: "Charlie", chips: 1000)

# 2. Criar sala e jogo
room = Room.create!(name: "Mesa Principal", max_players: 6)
room.players << [alice, bob, charlie]
game = room.create_game!

# 3. Iniciar o jogo
engine = Poker::GameEngine.new(game)
engine.start(room.players)

# Estado inicial (pre-flop):
# - Alice tem 2 cartas fechadas
# - Bob pagou Small Blind (5 fichas)
# - Charlie pagou Big Blind (10 fichas)
# - Pot = 15
# - É a vez de Alice

# 4. PRE-FLOP - Rodada de apostas
# Alice decide fazer CALL (cobrir o big blind)
engine.apply_action(player_id: alice.id, action: "call")
# Alice agora tem 990 fichas, pot = 25

# Bob decide fazer RAISE de 20
engine.apply_action(player_id: bob.id, action: "raise", amount: 20)
# Bob agora tem 975 fichas (pagou 5+25 = 30 total), pot = 50

# Charlie decide CALL (cobrir o raise)
engine.apply_action(player_id: charlie.id, action: "call")
# Charlie agora tem 970 fichas (pagou 10+20 = 30 total), pot = 80

# Alice decide CALL (cobrir o raise)
engine.apply_action(player_id: alice.id, action: "call")
# Alice agora tem 970 fichas (pagou 10+20 = 30 total), pot = 110

# Rodada completa, avançar para o flop
engine.next_phase

# 5. FLOP - 3 cartas reveladas
# Cartas na mesa: ["AH", "KS", "QD"]
# É a vez de Bob (primeiro após o dealer)

# Bob faz CHECK
engine.apply_action(player_id: bob.id, action: "check")

# Charlie faz BET de 50
engine.apply_action(player_id: charlie.id, action: "bet", amount: 50)

# Alice faz FOLD (desiste)
engine.apply_action(player_id: alice.id, action: "fold")

# Bob faz CALL
engine.apply_action(player_id: bob.id, action: "call")
# pot = 210

# Avançar para o turn
engine.next_phase

# 6. TURN - 4ª carta revelada
# Cartas na mesa: ["AH", "KS", "QD", "JC"]

# Bob faz CHECK
engine.apply_action(player_id: bob.id, action: "check")

# Charlie faz CHECK
engine.apply_action(player_id: charlie.id, action: "check")

# Avançar para o river
engine.next_phase

# 7. RIVER - 5ª carta revelada
# Cartas na mesa: ["AH", "KS", "QD", "JC", "TH"]

# Bob faz BET de 100
engine.apply_action(player_id: bob.id, action: "bet", amount: 100)

# Charlie faz CALL
engine.apply_action(player_id: charlie.id, action: "call")
# pot = 410

# Avançar para showdown
result = engine.next_phase

# 8. SHOWDOWN - Resultado
# result contém:
# {
#   winners: [
#     {
#       id: bob.id,
#       name: "Bob",
#       hand: "Straight",
#       cards: ["AH", "KD"],
#       amount_won: 410
#     }
#   ],
#   pot: 410,
#   community_cards: ["AH", "KS", "QD", "JC", "TH"]
# }
```

## 🃏 Exemplo 2: Verificar Estado do Jogo para um Jogador

```ruby
engine = Poker::GameEngine.new(game)
state = engine.state_for_player(alice.id)

# {
#   phase: "flop",
#   pot: 210,
#   current_bet: 50,
#   current_turn_player_id: bob.id,
#   community_cards: ["AH", "KS", "QD"],
#   your_cards: ["AS", "KH"],              # Só Alice vê suas cartas
#   your_chips: 970,
#   your_current_bet: 30,
#   players: [
#     {
#       id: alice.id,
#       name: "Alice",
#       chips: 970,
#       current_bet: 30,
#       folded: false,
#       cards: ["AS", "KH"]                # Alice vê suas próprias cartas
#     },
#     {
#       id: bob.id,
#       name: "Bob",
#       chips: 925,
#       current_bet: 50,
#       folded: false,
#       cards: ["XX", "XX"]                # Alice NÃO vê as cartas do Bob
#     },
#     {
#       id: charlie.id,
#       name: "Charlie",
#       chips: 920,
#       current_bet: 50,
#       folded: false,
#       cards: ["XX", "XX"]                # Alice NÃO vê as cartas do Charlie
#     }
#   ]
# }
```

## 🏆 Exemplo 3: Diferentes Resultados de Mãos

### Royal Flush (Melhor mão possível)
```ruby
# Jogador tem: ["AH", "KH"]
# Mesa: ["QH", "JH", "TH", "2C", "3D"]
# Resultado: Royal Flush (A♥ K♥ Q♥ J♥ T♥)
```

### Four of a Kind (Quadra)
```ruby
# Jogador tem: ["KH", "KD"]
# Mesa: ["KC", "KS", "7H", "3C", "2D"]
# Resultado: Four of a Kind - Reis (K♥ K♦ K♣ K♠ 7♥)
```

### Full House (Casa Cheia)
```ruby
# Jogador tem: ["QH", "QD"]
# Mesa: ["QS", "7C", "7H", "3D", "2S"]
# Resultado: Full House - Damas e Setes (Q♥ Q♦ Q♠ 7♣ 7♥)
```

### Straight (Sequência)
```ruby
# Jogador tem: ["9H", "8D"]
# Mesa: ["7S", "6C", "5H", "KD", "2S"]
# Resultado: Straight - Nine High (9♥ 8♦ 7♠ 6♣ 5♥)
```

### Wheel (A-2-3-4-5)
```ruby
# Jogador tem: ["AH", "2D"]
# Mesa: ["3S", "4C", "5H", "KD", "QS"]
# Resultado: Straight - Five High (5♥ 4♣ 3♠ 2♦ A♥)
# Nota: O Ás vale 1 neste caso
```

## ⚠️ Exemplo 4: Tratamento de Erros

```ruby
# Tentar fazer CHECK quando há aposta
result = engine.apply_action(player_id: alice.id, action: "check")
# => { error: "Você precisa cobrir a aposta ou desistir" }

# Tentar agir fora da vez
result = engine.apply_action(player_id: charlie.id, action: "call")
# => { error: "Não é sua vez" }

# Raise muito pequeno
result = engine.apply_action(player_id: bob.id, action: "raise", amount: 5)
# => { error: "Raise mínimo é 10" }

# Fichas insuficientes
result = engine.apply_action(player_id: alice.id, action: "raise", amount: 2000)
# => { error: "Fichas insuficientes" }
```

## 🔄 Exemplo 5: All-in (Todas as fichas)

```ruby
# Bob tem apenas 50 fichas restantes
# Aposta atual é 100

# Bob vai all-in automaticamente ao fazer call
engine.apply_action(player_id: bob.id, action: "call")
# Bob aposta suas últimas 50 fichas
# Bob agora tem 0 fichas e está all-in

# Nota: Em versões futuras, isso criaria um side pot
```

## 🎯 Exemplo 6: Vitória por Fold

```ruby
# Apenas 3 jogadores na mesa

# Alice faz FOLD
engine.apply_action(player_id: alice.id, action: "fold")

# Bob faz FOLD
result = engine.apply_action(player_id: bob.id, action: "fold")

# Charlie vence automaticamente sem mostrar cartas
# {
#   winner_id: charlie.id,
#   winner_name: "Charlie",
#   pot: 150,
#   winning_hand: "Todos desistiram"
# }
```

## 📊 Exemplo 7: Empate (Split Pot)

```ruby
# Bob tem: ["AH", "KD"]
# Charlie tem: ["AS", "KC"]
# Mesa: ["QH", "JD", "TC", "9S", "8H"]

# Ambos têm Straight (A-K-Q-J-T)
result = engine.next_phase  # Showdown

# {
#   winners: [
#     {
#       id: bob.id,
#       name: "Bob",
#       hand: "Straight",
#       amount_won: 205
#     },
#     {
#       id: charlie.id,
#       name: "Charlie",
#       hand: "Straight",
#       amount_won: 205
#     }
#   ],
#   pot: 410,
#   community_cards: ["QH", "JD", "TC", "9S", "8H"]
# }
# O pot de 410 foi dividido: 205 para cada
```

## 🧪 Exemplo 8: Testando o Hand Evaluator

```ruby
# Testar avaliação de mão
player_cards = ["AH", "KH"]
community_cards = ["QH", "JH", "TH", "2C", "3D"]

hand = Poker::HandEvaluator.evaluate(player_cards, community_cards)
# {
#   rank: :royal_flush,
#   rank_value: 10,
#   name: "Royal Flush",
#   cards: ["AH", "KH", "QH", "JH", "TH"]
# }

# Comparar duas mãos
hand1 = { rank_value: 8, tie_breaker: [13, 5] }  # Four of a Kind - Kings
hand2 = { rank_value: 8, tie_breaker: [12, 7] }  # Four of a Kind - Queens

Poker::HandEvaluator.compare(hand1, hand2)
# => 1 (hand1 vence)
```

## 🎲 Exemplo 9: Integração com Controller

```ruby
# No controller (rooms_controller.rb)
class RoomsController < ApplicationController
  def player_action
    room = Room.find(params[:id])
    game = room.game
    
    engine = Poker::GameEngine.new(game)
    result = engine.apply_action(
      player_id: params[:player_id],
      action: params[:action],
      amount: params[:amount]
    )
    
    if result[:error]
      render json: { error: result[:error] }, status: :unprocessable_entity
    else
      # Broadcast para todos os jogadores via ActionCable
      RoomChannel.broadcast_to(room, {
        type: "player_action",
        state: engine.state_for_player(params[:player_id])
      })
      
      render json: { success: true, state: result }
    end
  end
end
```

## 💡 Dicas de Uso

1. **Sempre verifique erros**: Todas as ações retornam `{ error: "mensagem" }` em caso de problema

2. **Use state_for_player**: Cada jogador só deve ver suas próprias cartas até o showdown

3. **Chame next_phase**: Quando `betting_round_complete?` retornar true

4. **Persista o estado**: O GameEngine salva automaticamente no banco após cada ação

5. **Broadcast via WebSocket**: Use ActionCable para atualizar todos os jogadores em tempo real
