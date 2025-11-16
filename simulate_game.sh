#!/bin/bash

# Script de simulação de uma partida completa de Texas Hold'em Poker
# Execute: bash simulate_game.sh

BASE_URL="http://localhost:3000"

echo "🎮 Iniciando simulação de partida de poker..."
echo ""

# 1. Criar jogadores
echo "👥 Criando jogadores..."
ALICE=$(curl -s -X POST $BASE_URL/players \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice", "chips": 1000}' | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

BOB=$(curl -s -X POST $BASE_URL/players \
  -H "Content-Type: application/json" \
  -d '{"name": "Bob", "chips": 1000}' | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

CHARLIE=$(curl -s -X POST $BASE_URL/players \
  -H "Content-Type: application/json" \
  -d '{"name": "Charlie", "chips": 1000}' | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

echo "✅ Alice (ID: $ALICE), Bob (ID: $BOB), Charlie (ID: $CHARLIE)"
echo ""

# 2. Criar sala
echo "🏠 Criando sala..."
ROOM=$(curl -s -X POST $BASE_URL/rooms \
  -H "Content-Type: application/json" \
  -d '{"room": {"name": "Mesa de Teste", "max_players": 6}}' | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

echo "✅ Sala criada (ID: $ROOM)"
echo ""

# 3. Jogadores entram na sala
echo "🚪 Jogadores entrando na sala..."
curl -s -X POST $BASE_URL/rooms/$ROOM/join \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $ALICE}" > /dev/null

curl -s -X POST $BASE_URL/rooms/$ROOM/join \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $BOB}" > /dev/null

curl -s -X POST $BASE_URL/rooms/$ROOM/join \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $CHARLIE}" > /dev/null

echo "✅ Todos os jogadores na sala"
echo ""

# 4. Iniciar jogo
echo "🎲 Iniciando o jogo..."
curl -s -X POST $BASE_URL/rooms/$ROOM/start > /dev/null
echo "✅ Jogo iniciado!"
echo ""

# 5. Ver estado inicial
echo "📊 Estado inicial do jogo:"
curl -s "$BASE_URL/rooms/$ROOM/state?player_id=$ALICE" | python3 -m json.tool
echo ""

sleep 2

# 6. PRE-FLOP - Rodada de apostas
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🃏 FASE: PRE-FLOP"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Descobrir quem é o current_turn_player_id
CURRENT=$(curl -s "$BASE_URL/rooms/$ROOM/state" | grep -o '"current_turn_player_id":[0-9]*' | grep -o '[0-9]*')

echo "🎯 Vez do jogador ID: $CURRENT"

# Determinar a ordem das ações baseado em quem é o current player
if [ "$CURRENT" == "$ALICE" ]; then
  PLAYER1=$ALICE
  NAME1="Alice"
  PLAYER2=$BOB
  NAME2="Bob"
  PLAYER3=$CHARLIE
  NAME3="Charlie"
elif [ "$CURRENT" == "$BOB" ]; then
  PLAYER1=$BOB
  NAME1="Bob"
  PLAYER2=$CHARLIE
  NAME2="Charlie"
  PLAYER3=$ALICE
  NAME3="Alice"
else
  PLAYER1=$CHARLIE
  NAME1="Charlie"
  PLAYER2=$ALICE
  NAME2="Alice"
  PLAYER3=$BOB
  NAME3="Bob"
fi

echo "♠️ $NAME1 faz CALL (iguala o big blind)"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $PLAYER1, \"action\": \"call\"}" | python3 -m json.tool
sleep 1

echo ""
echo "♥️ $NAME2 faz RAISE de 20"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $PLAYER2, \"action\": \"raise\", \"amount\": 20}" | python3 -m json.tool
sleep 1

echo ""
echo "♦️ $NAME3 faz CALL (iguala o raise)"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $PLAYER3, \"action\": \"call\"}" | python3 -m json.tool
sleep 1

echo ""
echo "♣️ $NAME1 faz CALL (iguala o raise)"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $PLAYER1, \"action\": \"call\"}" | python3 -m json.tool
sleep 1

echo ""
echo "⏭️ Avançando para o FLOP..."
curl -s -X POST $BASE_URL/rooms/$ROOM/next_phase | python3 -m json.tool
sleep 2

# 7. FLOP
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🃏 FASE: FLOP"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Atualizar current player
CURRENT=$(curl -s "$BASE_URL/rooms/$ROOM/state" | grep -o '"current_turn_player_id":[0-9]*' | grep -o '[0-9]*')

# Determinar ordem novamente
if [ "$CURRENT" == "$ALICE" ]; then
  P1=$ALICE; N1="Alice"
  P2=$BOB; N2="Bob"
  P3=$CHARLIE; N3="Charlie"
elif [ "$CURRENT" == "$BOB" ]; then
  P1=$BOB; N1="Bob"
  P2=$CHARLIE; N2="Charlie"
  P3=$ALICE; N3="Alice"
else
  P1=$CHARLIE; N1="Charlie"
  P2=$ALICE; N2="Alice"
  P3=$BOB; N3="Bob"
fi

echo "🎯 Vez do jogador ID: $CURRENT ($N1)"
echo ""

echo "♠️ $N1 faz CHECK"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $P1, \"action\": \"check\"}" > /dev/null
sleep 1

echo "♥️ $N2 faz BET de 50"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $P2, \"action\": \"bet\", \"amount\": 50}" > /dev/null
sleep 1

echo "♦️ $N3 faz FOLD (desiste)"
FOLD_RESULT=$(curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $P3, \"action\": \"fold\"}")
echo "$FOLD_RESULT" | python3 -m json.tool
sleep 1

echo ""
echo "🔍 DEBUG - Estado após FOLD:"
curl -s "$BASE_URL/rooms/$ROOM/state" | python3 -m json.tool | grep -A 3 "\"folded\""
echo ""
sleep 1

echo "♣️ $N1 faz CALL (iguala a aposta)"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $P1, \"action\": \"call\"}" > /dev/null
sleep 1

echo ""
echo "⏭️ Avançando para o TURN..."
curl -s -X POST $BASE_URL/rooms/$ROOM/next_phase > /dev/null
sleep 2

# 8. TURN
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🃏 FASE: TURN"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

CURRENT=$(curl -s "$BASE_URL/rooms/$ROOM/state" | grep -o '"current_turn_player_id":[0-9]*' | grep -o '[0-9]*')

# Só ficaram 2 jogadores (P1 e P2)
if [ "$CURRENT" == "$P1" ]; then
  F1=$P1; FN1=$N1
  F2=$P2; FN2=$N2
else
  F1=$P2; FN1=$N2
  F2=$P1; FN2=$N1
fi

echo "🎯 Vez do jogador ID: $CURRENT ($FN1)"
echo ""

echo "♠️ $FN1 faz CHECK"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $F1, \"action\": \"check\"}" > /dev/null
sleep 1

echo "♥️ $FN2 faz CHECK"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $F2, \"action\": \"check\"}" > /dev/null
sleep 1

echo ""
echo "⏭️ Avançando para o RIVER..."
curl -s -X POST $BASE_URL/rooms/$ROOM/next_phase > /dev/null
sleep 2

# 9. RIVER
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🃏 FASE: RIVER"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

CURRENT=$(curl -s "$BASE_URL/rooms/$ROOM/state" | grep -o '"current_turn_player_id":[0-9]*' | grep -o '[0-9]*')

if [ "$CURRENT" == "$F1" ]; then
  R1=$F1; RN1=$FN1
  R2=$F2; RN2=$FN2
else
  R1=$F2; RN1=$FN2
  R2=$F1; RN2=$FN1
fi

echo "🎯 Vez do jogador ID: $CURRENT ($RN1)"
echo ""

echo "♠️ $RN1 faz CHECK"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $R1, \"action\": \"check\"}" > /dev/null
sleep 1

echo "♥️ $RN2 faz CHECK"
curl -s -X POST $BASE_URL/rooms/$ROOM/action \
  -H "Content-Type: application/json" \
  -d "{\"player_id\": $R2, \"action\": \"check\"}" > /dev/null
sleep 1

echo ""
echo "⏭️ Avançando para o SHOWDOWN..."
RESULT=$(curl -s -X POST $BASE_URL/rooms/$ROOM/next_phase)
sleep 1

# 10. SHOWDOWN
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🏆 SHOWDOWN - RESULTADO FINAL"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "$RESULT" | python3 -m json.tool

echo ""
echo "📊 Estado final do jogo:"
curl -s "$BASE_URL/rooms/$ROOM/state" | python3 -m json.tool

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Simulação completa!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
