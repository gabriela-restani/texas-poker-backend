# Regras do Texas Hold'em Poker - Implementação

## 📚 O que foi implementado

### 1. **HandEvaluator** - Avaliador de Mãos

Avalia e compara mãos de poker seguindo as regras oficiais do Texas Hold'em.

#### Ranking das Mãos (da mais forte para a mais fraca):

1. **Royal Flush** - A♠ K♠ Q♠ J♠ T♠ (sequência do 10 ao Ás do mesmo naipe)
2. **Straight Flush** - 9♥ 8♥ 7♥ 6♥ 5♥ (sequência de 5 cartas do mesmo naipe)
3. **Four of a Kind** - K♦ K♠ K♥ K♣ 3♠ (4 cartas iguais)
4. **Full House** - Q♦ Q♠ Q♥ 7♣ 7♠ (trinca + par)
5. **Flush** - A♠ J♠ 8♠ 4♠ 2♠ (5 cartas do mesmo naipe)
6. **Straight** - 9♦ 8♣ 7♥ 6♠ 5♦ (sequência de 5 cartas)
7. **Three of a Kind** - 8♦ 8♠ 8♥ K♣ 2♠ (3 cartas iguais)
8. **Two Pair** - J♦ J♠ 5♥ 5♣ A♠ (dois pares)
9. **Pair** - 9♦ 9♠ A♥ K♣ 3♠ (um par)
10. **High Card** - A♦ K♠ 8♥ 5♣ 3♠ (carta mais alta)

#### Como funciona:
- Recebe 2 cartas do jogador + 5 cartas comunitárias
- Testa todas as combinações possíveis de 5 cartas
- Retorna a melhor mão encontrada
- Compara mãos usando ranking + desempatadores (kickers)

### 2. **BettingManager** - Gerenciador de Apostas

Controla todas as ações de apostas no jogo.

#### Ações disponíveis:

**FOLD** (Desistir)
- Jogador abandona a mão
- Perde todas as fichas já apostadas no pot
- Se sobrar apenas 1 jogador ativo, ele vence automaticamente

**CHECK** (Passar)
- Só pode ser usado quando não há aposta a cobrir
- Passa a vez sem apostar
- Geralmente usado no início de uma rodada

**CALL** (Cobrir)
- Iguala a aposta atual
- Exemplo: se a aposta é 50 e você apostou 20, você paga mais 30
- Se não tiver fichas suficientes, vai all-in com o que tem

**BET** (Apostar)
- Primeira aposta de uma rodada
- Só pode ser usado quando ninguém apostou ainda
- Define a aposta mínima que os outros precisam cobrir

**RAISE** (Aumentar)
- Cobre a aposta atual E aumenta ainda mais
- Exemplo: se a aposta é 50, você pode fazer raise de 50, totalizando 100
- Existe um raise mínimo (geralmente o valor do big blind)

#### Regras de Apostas:
- Cada rodada de apostas continua até que todos tenham igualado a maior aposta
- Blinds: Small Blind = 5, Big Blind = 10 (valores fixos no código)
- Raise mínimo = valor do Big Blind (10)

### 3. **GameEngine** - Motor do Jogo

Controla o fluxo completo de uma partida de poker.

#### Fases do Jogo:

**1. PRE-FLOP** (Antes do Flop)
- Cada jogador recebe 2 cartas fechadas
- Small Blind e Big Blind são colocados automaticamente
- Primeiro a agir é o jogador depois do Big Blind
- Rodada de apostas

**2. FLOP**
- Queima 1 carta (descarta)
- Revela 3 cartas comunitárias na mesa
- Nova rodada de apostas
- Primeiro a agir é o jogador depois do dealer

**3. TURN** (Quarta Carta)
- Queima 1 carta
- Revela 1 carta comunitária (4ª carta)
- Nova rodada de apostas

**4. RIVER** (Quinta Carta)
- Queima 1 carta
- Revela 1 carta comunitária (5ª e última carta)
- Última rodada de apostas

**5. SHOWDOWN** (Revelação)
- Jogadores mostram suas cartas
- O sistema avalia todas as mãos
- Determina o vencedor (ou vencedores em caso de empate)
- Distribui o pot

#### Estrutura do Jogo:

**Dealer Button**: Roda a cada mão, determina ordem de ação
**Small Blind**: Jogador à esquerda do dealer, posta metade do big blind
**Big Blind**: Jogador à esquerda do small blind, posta o big blind completo

**Ordem de ação**:
- Pre-flop: começa depois do big blind
- Outras rodadas: começa depois do dealer

#### Queimar Cartas:
Antes de revelar o flop, turn e river, uma carta é descartada (queimada). Isso previne trapaça caso alguém tenha visto a carta do topo.

## 🎮 Fluxo de um Jogo Completo

```
1. Jogadores entram na sala
2. start() é chamado
   └─ Distribui 2 cartas para cada jogador
   └─ Coloca os blinds
   └─ Inicia no pre-flop
   
3. PRE-FLOP - Rodada de Apostas
   └─ Jogadores fazem bet/raise/call/fold/check
   └─ Quando todos igualarem a aposta, chama next_phase()
   
4. FLOP - Revela 3 cartas
   └─ Nova rodada de apostas
   └─ next_phase()
   
5. TURN - Revela 1 carta
   └─ Nova rodada de apostas
   └─ next_phase()
   
6. RIVER - Revela 1 carta
   └─ Última rodada de apostas
   └─ next_phase()
   
7. SHOWDOWN
   └─ determine_winner() avalia todas as mãos
   └─ Distribui o pot
   └─ Jogo termina
```

## 🃏 Formato das Cartas

Cartas são representadas como strings de 2 caracteres:
- Primeiro caractere = Rank (valor): `2-9`, `T` (10), `J`, `Q`, `K`, `A`
- Segundo caractere = Suit (naipe): `H` (Hearts/Copas), `D` (Diamonds/Ouros), `C` (Clubs/Paus), `S` (Spades/Espadas)

Exemplos:
- `"AH"` = Ás de Copas
- `"KS"` = Rei de Espadas
- `"TC"` = 10 de Paus
- `"2D"` = 2 de Ouros

## 💡 Desempates

Quando dois jogadores têm a mesma categoria de mão (ex: ambos têm um par), o desempate funciona assim:

1. **Compara o valor principal** (ex: par de Reis vence par de 10s)
2. **Se empatar, compara os kickers** (cartas restantes em ordem decrescente)
3. **Se ainda empatar, o pot é dividido igualmente**

Exemplo:
- Jogador A: Par de 8s com kickers A, K, 5
- Jogador B: Par de 8s com kickers A, Q, 7
- Vencedor: Jogador A (o K vence o Q no segundo kicker)

## 🔄 Estado do Jogo

O estado (`state`) armazena tudo em JSON:

```ruby
{
  "phase" => "flop",                    # Fase atual
  "pot" => 150,                          # Total de fichas no pot
  "current_bet" => 50,                   # Aposta atual a ser coberta
  "community_cards" => ["AH", "KS", "QD"], # Cartas na mesa
  "dealer_idx" => 0,                     # Posição do dealer
  "current_turn_player_id" => 5,         # De quem é a vez
  "players" => [
    {
      "id" => 1,
      "name" => "Alice",
      "chips" => 950,                    # Fichas restantes
      "cards" => ["AS", "KH"],           # Cartas do jogador
      "current_bet" => 50,               # Quanto apostou nesta rodada
      "folded" => false                  # Se desistiu
    }
  ]
}
```

## 🎯 Casos Especiais

**All-in**: Quando um jogador aposta todas as suas fichas
**Split Pot**: Quando há empate, o pot é dividido igualmente
**Wheel (A-2-3-4-5)**: Sequência especial onde o Ás vale 1
**Fold antes do showdown**: Se todos menos 1 desistirem, esse vence sem mostrar cartas

## 🚀 Próximos Passos Possíveis

- [ ] Side pots (quando alguém vai all-in com menos fichas)
- [ ] Torneios multi-mesa
- [ ] Blinds progressivos
- [ ] Estatísticas de jogadores
- [ ] Replay de mãos
- [ ] Chat entre jogadores
