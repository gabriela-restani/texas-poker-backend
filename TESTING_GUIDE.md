# 🧪 Guia de Testes - Texas Hold'em Poker API

## 🚀 Configuração Inicial

### 1. Subir o servidor

```bash
# Certifique-se de ter o Redis rodando (necessário para ActionCable)
redis-server

# Em outro terminal, suba o Rails
rails server
```

O servidor estará em `http://localhost:3000`

---

## 📡 Testando com HTTP (REST API)

### Criar Jogadores

```bash
# Criar Alice
curl -X POST http://localhost:3000/players \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice", "chips": 1000}'

# Criar Bob
curl -X POST http://localhost:3000/players \
  -H "Content-Type: application/json" \
  -d '{"name": "Bob", "chips": 1000}'

# Criar Charlie
curl -X POST http://localhost:3000/players \
  -H "Content-Type: application/json" \
  -d '{"name": "Charlie", "chips": 1000}'
```

**Resposta esperada:**
```json
{
  "id": 1,
  "name": "Alice",
  "chips": 1000
}
```

### Criar uma Sala

```bash
curl -X POST http://localhost:3000/rooms \
  -H "Content-Type: application/json" \
  -d '{"room": {"name": "Mesa VIP", "max_players": 6}}'
```

**Resposta esperada:**
```json
{
  "id": 1,
  "name": "Mesa VIP",
  "max_players": 6
}
```

### Listar Salas

```bash
curl http://localhost:3000/rooms
```

### Jogadores Entram na Sala

```bash
# Alice entra (assumindo room_id=1, player_id=1)
curl -X POST http://localhost:3000/rooms/1/join \
  -H "Content-Type: application/json" \
  -d '{"player_id": 1}'

# Bob entra (player_id=2)
curl -X POST http://localhost:3000/rooms/1/join \
  -H "Content-Type: application/json" \
  -d '{"player_id": 2}'

# Charlie entra (player_id=3)
curl -X POST http://localhost:3000/rooms/1/join \
  -H "Content-Type: application/json" \
  -d '{"player_id": 3}'
```

### Iniciar o Jogo

```bash
curl -X POST http://localhost:3000/rooms/1/start
```

**Resposta esperada:**
```json
{
  "message": "Jogo iniciado",
  "game_id": 1
}
```

### Fazer Ações (Call, Raise, Fold, etc)

```bash
# Alice faz CALL (assumindo que é a vez dela)
curl -X POST http://localhost:3000/rooms/1/action \
  -H "Content-Type: application/json" \
  -d '{"player_id": 1, "action": "call"}'

# Bob faz RAISE de 20
curl -X POST http://localhost:3000/rooms/1/action \
  -H "Content-Type: application/json" \
  -d '{"player_id": 2, "action": "raise", "amount": 20}'

# Charlie faz FOLD
curl -X POST http://localhost:3000/rooms/1/action \
  -H "Content-Type: application/json" \
  -d '{"player_id": 3, "action": "fold"}'
```

### Avançar para Próxima Fase

```bash
# Após todos apostarem, avança para FLOP, TURN, RIVER ou SHOWDOWN
curl -X POST http://localhost:3000/rooms/1/next_phase
```

---

## 🔌 Testando com WebSocket (ActionCable)

### Opção 1: Usar o Console do Rails

Abra o console do Rails:

```bash
rails console
```

Depois execute:

```ruby
# Criar jogadores e sala
alice = Player.create!(name: "Alice", chips: 1000)
bob = Player.create!(name: "Bob", chips: 1000)
charlie = Player.create!(name: "Charlie", chips: 1000)

room = Room.create!(name: "Mesa Principal", max_players: 6)
room.players << [alice, bob, charlie]

game = room.create_game!
engine = Poker::GameEngine.new(game)
engine.start(room.players)

# Broadcast manual de teste
RoomChannel.broadcast_to room, {
  type: "test_message",
  message: "Olá do servidor!",
  timestamp: Time.current
}
```

### Opção 2: Cliente JavaScript (via Browser Console)

Abra o browser em qualquer página (ex: `about:blank`) e cole no console:

```javascript
// Conecta ao WebSocket
const cable = ActionCable.createConsumer('ws://localhost:3000/cable');

// Se inscreve no canal da sala 1 como jogador 1
const roomChannel = cable.subscriptions.create(
  {
    channel: 'RoomChannel',
    room_id: 1,
    player_id: 1
  },
  {
    connected() {
      console.log('✅ Conectado ao RoomChannel!');
    },
    
    disconnected() {
      console.log('❌ Desconectado do RoomChannel');
    },
    
    received(data) {
      console.log('📨 Mensagem recebida:', data);
      
      // Mostra o estado do jogo de forma bonita
      if (data.state) {
        console.log(`
🎮 Estado do Jogo:
  Fase: ${data.state.phase}
  Pot: ${data.state.pot}
  Aposta atual: ${data.state.current_bet}
  Suas cartas: ${data.state.your_cards?.join(', ')}
  Suas fichas: ${data.state.your_chips}
  Cartas comunitárias: ${data.state.community_cards?.join(', ')}
        `);
      }
    },
    
    // Métodos para enviar ações
    makeAction(action, amount = null) {
      this.perform('player_action', { action, amount });
    },
    
    nextPhase() {
      this.perform('next_phase', {});
    }
  }
);

// Agora você pode fazer:
// roomChannel.makeAction('call');
// roomChannel.makeAction('raise', 50);
// roomChannel.makeAction('fold');
// roomChannel.nextPhase();
```

### Opção 3: wscat (Ferramenta CLI)

Instale o wscat:
```bash
npm install -g wscat
```

Conecte ao WebSocket:
```bash
wscat -c ws://localhost:3000/cable
```

Envie a inscrição no canal:
```json
{
  "command": "subscribe",
  "identifier": "{\"channel\":\"RoomChannel\",\"room_id\":1,\"player_id\":1}"
}
```

Envie uma ação:
```json
{
  "command": "message",
  "identifier": "{\"channel\":\"RoomChannel\",\"room_id\":1,\"player_id\":1}",
  "data": "{\"action\":\"player_action\",\"action\":\"call\"}"
}
```

---

## 🎯 Fluxo Completo de Teste

### Cenário: 3 jogadores jogam uma mão completa

```bash
# 1. Criar jogadores
curl -X POST http://localhost:3000/players -H "Content-Type: application/json" -d '{"name": "Alice", "chips": 1000}'
curl -X POST http://localhost:3000/players -H "Content-Type: application/json" -d '{"name": "Bob", "chips": 1000}'
curl -X POST http://localhost:3000/players -H "Content-Type: application/json" -d '{"name": "Charlie", "chips": 1000}'

# 2. Criar sala
curl -X POST http://localhost:3000/rooms -H "Content-Type: application/json" -d '{"room": {"name": "Mesa VIP", "max_players": 6}}'

# 3. Jogadores entram
curl -X POST http://localhost:3000/rooms/1/join -H "Content-Type: application/json" -d '{"player_id": 1}'
curl -X POST http://localhost:3000/rooms/1/join -H "Content-Type: application/json" -d '{"player_id": 2}'
curl -X POST http://localhost:3000/rooms/1/join -H "Content-Type: application/json" -d '{"player_id": 3}'

# 4. Iniciar jogo
curl -X POST http://localhost:3000/rooms/1/start

# 5. PRE-FLOP - Rodada de apostas
# Alice (player 1) é a primeira a agir (depois do big blind)
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 1, "action": "call"}'

# Bob (player 2) - small blind - faz raise
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 2, "action": "raise", "amount": 20}'

# Charlie (player 3) - big blind - faz call
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 3, "action": "call"}'

# Alice faz call do raise
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 1, "action": "call"}'

# 6. Avançar para FLOP
curl -X POST http://localhost:3000/rooms/1/next_phase

# 7. FLOP - Nova rodada de apostas
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 2, "action": "check"}'
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 3, "action": "bet", "amount": 50}'
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 1, "action": "fold"}'
curl -X POST http://localhost:3000/rooms/1/action -H "Content-Type: application/json" -d '{"player_id": 2, "action": "call"}'

# 8. Avançar para TURN
curl -X POST http://localhost:3000/rooms/1/next_phase

# Continue assim até o SHOWDOWN...
```

---

## 🎲 Como Saber a Vez de Cada Jogador

### Via Console Rails

```ruby
rails console

# Carregar o jogo
game = Game.last
engine = Poker::GameEngine.new(game)

# Ver estado para um jogador específico
state = engine.state_for_player(1)

# O campo 'current_turn_player_id' indica quem deve jogar
puts "Vez do jogador ID: #{state[:current_turn_player_id]}"
puts "Fase atual: #{state[:phase]}"
puts "Aposta atual: #{state[:current_bet]}"

# Ver o estado completo
pp game.state
# Procure por "current_turn_player_id" => 2  (por exemplo)
```

### Via WebSocket/HTTP Response

Toda vez que você faz uma ação ou o jogo avança de fase, a resposta inclui o estado do jogo:

```json
{
  "type": "player_action",
  "state": {
    "phase": "pre_flop",
    "pot": 30,
    "current_bet": 10,
    "current_turn_player_id": 2,  ← Este é o ID do jogador que deve agir
    "community_cards": [],
    "your_cards": ["A♠", "K♠"],
    "your_chips": 990,
    "players": [
      {
        "id": 1,
        "name": "Alice",
        "chips": 990,
        "current_bet": 10,
        "folded": false
      },
      {
        "id": 2,  ← Este jogador deve agir agora
        "name": "Bob",
        "chips": 995,
        "current_bet": 5,
        "folded": false
      }
    ]
  }
}
```

### Resumo dos Campos Importantes

- **`current_turn_player_id`**: ID do jogador que deve agir agora
- **`phase`**: Fase atual (pre_flop, flop, turn, river, showdown)
- **`current_bet`**: Valor da aposta atual na mesa
- **`pot`**: Total de fichas no pote
- **`players[].folded`**: Se `true`, o jogador desistiu
- **`players[].current_bet`**: Quanto cada jogador apostou nesta rodada

### Ordem de Jogada

1. **Pre-flop**: Começa com o jogador após o big blind (posição UTG - Under The Gun)
2. **Flop, Turn, River**: Começa com o small blind (ou o primeiro jogador ativo após ele)
3. **Rodada completa**: Todos os jogadores ativos devem igualar a aposta ou desistir

---

## 🐛 Debugging

### Ver o estado do jogo no console Rails

```ruby
rails console

# Carregar o jogo
game = Game.last
engine = Poker::GameEngine.new(game)

# Ver estado completo
pp game.state

# Ver estado para um jogador específico
pp engine.state_for_player(1)
```

### Ver logs do ActionCable

Os logs do WebSocket aparecem automaticamente no terminal do Rails. Procure por:
```
[ActionCable] RoomChannel transmitting...
[ActionCable] RoomChannel streaming from room:1
```

### Verificar conexão Redis

```bash
redis-cli ping
# Deve retornar: PONG
```

---

## 📋 Checklist de Testes

- [ ] Criar jogadores via API
- [ ] Criar sala via API
- [ ] Jogadores entram na sala
- [ ] Listar salas mostra jogadores corretos
- [ ] Iniciar jogo distribui cartas e blinds
- [ ] Ações de apostas funcionam (call, raise, fold, check, bet)
- [ ] Validações impedem ações inválidas
- [ ] Avançar de fase funciona (pre-flop → flop → turn → river → showdown)
- [ ] Showdown determina vencedor corretamente
- [ ] WebSocket notifica todos os jogadores
- [ ] Jogador desconectar envia notificação
- [ ] Estado do jogo é diferente para cada jogador (cartas privadas)

---

## 🎨 Exemplo de Cliente Web Simples

Salve como `test_client.html` e abra no navegador:

```html
<!DOCTYPE html>
<html>
<head>
  <title>Poker Test Client</title>
  <script src="https://cdn.jsdelivr.net/npm/@rails/actioncable@7.0.0/app/assets/javascripts/actioncable.js"></script>
</head>
<body>
  <h1>🎮 Texas Hold'em Poker - Cliente de Teste</h1>
  
  <div>
    <label>Room ID: <input type="number" id="roomId" value="1"></label>
    <label>Player ID: <input type="number" id="playerId" value="1"></label>
    <button onclick="connect()">Conectar</button>
    <button onclick="disconnect()">Desconectar</button>
  </div>

  <div>
    <h3>Ações:</h3>
    <button onclick="sendAction('call')">CALL</button>
    <button onclick="sendAction('check')">CHECK</button>
    <button onclick="sendAction('fold')">FOLD</button>
    <button onclick="sendAction('bet', prompt('Valor?'))">BET</button>
    <button onclick="sendAction('raise', prompt('Valor?'))">RAISE</button>
    <button onclick="nextPhase()">Next Phase</button>
  </div>

  <div>
    <h3>Estado do Jogo:</h3>
    <pre id="gameState">Aguardando conexão...</pre>
  </div>

  <div>
    <h3>Mensagens:</h3>
    <div id="messages" style="height: 300px; overflow-y: scroll; border: 1px solid #ccc; padding: 10px;"></div>
  </div>

  <script>
    let cable = null;
    let roomChannel = null;

    function connect() {
      const roomId = document.getElementById('roomId').value;
      const playerId = document.getElementById('playerId').value;

      cable = ActionCable.createConsumer('ws://localhost:3000/cable');
      
      roomChannel = cable.subscriptions.create(
        {
          channel: 'RoomChannel',
          room_id: roomId,
          player_id: playerId
        },
        {
          connected() {
            addMessage('✅ Conectado!', 'green');
          },
          
          disconnected() {
            addMessage('❌ Desconectado', 'red');
          },
          
          received(data) {
            addMessage('📨 ' + JSON.stringify(data, null, 2), 'blue');
            
            if (data.state) {
              document.getElementById('gameState').textContent = JSON.stringify(data.state, null, 2);
            }
          }
        }
      );
    }

    function disconnect() {
      if (cable) cable.disconnect();
      addMessage('Desconectado manualmente', 'orange');
    }

    function sendAction(action, amount = null) {
      if (!roomChannel) {
        alert('Conecte primeiro!');
        return;
      }
      
      roomChannel.perform('player_action', { action, amount });
      addMessage(`➡️ Enviado: ${action} ${amount || ''}`, 'purple');
    }

    function nextPhase() {
      if (!roomChannel) {
        alert('Conecte primeiro!');
        return;
      }
      
      roomChannel.perform('next_phase', {});
      addMessage('➡️ Avançando fase...', 'purple');
    }

    function addMessage(msg, color) {
      const div = document.createElement('div');
      div.style.color = color;
      div.textContent = new Date().toLocaleTimeString() + ' - ' + msg;
      document.getElementById('messages').prepend(div);
    }
  </script>
</body>
</html>
```

---

## 🚨 Erros Comuns

**Erro: "Can't verify CSRF token authenticity"**
- Solução: ActionCable já está configurado para ignorar CSRF em development

**Erro: "Redis connection refused"**
- Solução: Inicie o Redis com `redis-server`

**Erro: "Couldn't find Player with 'id'=1"**
- Solução: Crie os jogadores primeiro via API

**Erro: "Mínimo 2 jogadores necessários"**
- Solução: Adicione pelo menos 2 jogadores na sala antes de iniciar

**Mensagens não chegam via WebSocket**
- Verifique se está inscrito no canal correto
- Confirme que room_id e player_id estão corretos
- Verifique os logs do Rails

---

Pronto! Agora você pode testar o jogo completo via **HTTP REST API** e **WebSocket (ActionCable)** 🎮🚀
