module Poker
  # Avalia e compara mãos de poker no Texas Hold'em
  # 
  # Exemplo de uso:
  #   minhas_cartas = ["AH", "KH"]  # Ás e Rei de Copas
  #   cartas_da_mesa = ["QH", "JH", "TH", "2C", "3D"]
  #   resultado = HandEvaluator.evaluate(minhas_cartas, cartas_da_mesa)
  #   # => { rank: :royal_flush, rank_value: 10, name: "Royal Flush", ... }
  class HandEvaluator
    # Força de cada tipo de mão (quanto maior, melhor)
    HAND_RANKINGS = {
      royal_flush: 10,        # A♥ K♥ Q♥ J♥ T♥ (sequência máxima do mesmo naipe)
      straight_flush: 9,      # 9♠ 8♠ 7♠ 6♠ 5♠ (sequência do mesmo naipe)
      four_of_a_kind: 8,      # K♦ K♠ K♥ K♣ 3♠ (4 cartas iguais - "quadra")
      full_house: 7,          # Q♦ Q♠ Q♥ 7♣ 7♠ (trinca + par - "casa cheia")
      flush: 6,               # A♠ J♠ 8♠ 4♠ 2♠ (5 cartas do mesmo naipe)
      straight: 5,            # 9♦ 8♣ 7♥ 6♠ 5♦ (sequência de 5 cartas)
      three_of_a_kind: 4,     # 8♦ 8♠ 8♥ K♣ 2♠ (3 cartas iguais - "trinca")
      two_pair: 3,            # J♦ J♠ 5♥ 5♣ A♠ (dois pares)
      pair: 2,                # 9♦ 9♠ A♥ K♣ 3♠ (um par)
      high_card: 1            # A♦ K♠ 8♥ 5♣ 3♠ (carta mais alta)
    }.freeze

    # Valor numérico de cada carta (Ás é a mais alta = 14)
    CARD_VALUES = {
      "2" => 2, "3" => 3, "4" => 4, "5" => 5, "6" => 6,
      "7" => 7, "8" => 8, "9" => 9, "T" => 10,  # T = 10
      "J" => 11,  # Valete
      "Q" => 12,  # Dama
      "K" => 13,  # Rei
      "A" => 14   # Ás (pode valer 1 na sequência A-2-3-4-5, mas isso é caso especial)
    }.freeze

    # Avalia a melhor mão possível combinando cartas do jogador + cartas da mesa
    # 
    # No poker, você tem 2 cartas na mão + 5 na mesa = 7 cartas totais
    # O jogo escolhe a melhor combinação de 5 cartas dessas 7
    #
    # @param cartas_do_jogador [Array<String>] 2 cartas privadas (ex: ["AH", "KH"])
    # @param cartas_comunitarias [Array<String>] 5 cartas da mesa (ex: ["QH", "JH", "TH", "2C", "3D"])
    # @return [Hash] Melhor mão encontrada com rank (tipo), valor e cartas usadas
    def self.evaluate(cartas_do_jogador, cartas_comunitarias)
      todas_cartas_disponiveis = cartas_do_jogador + cartas_comunitarias
      
      # Testa TODAS as combinações possíveis de 5 cartas e escolhe a melhor
      # Exemplo: com 7 cartas, existem 21 combinações diferentes de 5 cartas
      melhor_mao_encontrada = todas_cartas_disponiveis.combination(5).map do |cinco_cartas|
        avaliar_combinacao_de_cinco_cartas(cinco_cartas)
      end.max_by { |mao| [mao[:rank_value], mao[:tie_breaker]] }

      melhor_mao_encontrada
    end

    # Compara duas mãos e diz qual é melhor
    # @return [Integer] 1 se mao1 vence, -1 se mao2 vence, 0 se empate
    def self.compare(mao1, mao2)
      if mao1[:rank_value] > mao2[:rank_value]
        1  # mao1 é melhor (ex: Flush vence Straight)
      elsif mao1[:rank_value] < mao2[:rank_value]
        -1  # mao2 é melhor
      else
        # Mesmo tipo de mão (ex: ambos têm par)
        # Desempata pelas cartas individuais (kickers)
        mao1[:tie_breaker] <=> mao2[:tie_breaker]
      end
    end

    private

    # Avalia exatamente 5 cartas e determina qual mão elas formam
    def self.avaliar_combinacao_de_cinco_cartas(cinco_cartas)
      # Separa as cartas em valores (A, K, Q...) e naipes (♥, ♦, ♣, ♠)
      # Exemplo: ["AH", "KH"] vira valores=["A","K"] e naipes=["H","H"]
      valores_das_cartas = cinco_cartas.map { |carta| carta[0] }  # Primeiro caractere = valor
      naipes_das_cartas = cinco_cartas.map { |carta| carta[1] }   # Segundo caractere = naipe
      
      # Conta quantas vezes cada valor aparece
      # Exemplo: ["K", "K", "K", "7", "3"] vira {"K"=>3, "7"=>1, "3"=>1}
      contagem_de_valores = valores_das_cartas.tally
      
      # Verifica se todas as 5 cartas são do mesmo naipe (Flush)
      todas_do_mesmo_naipe = naipes_das_cartas.uniq.length == 1
      
      # Verifica se formam uma sequência (ex: 9-8-7-6-5)
      eh_sequencia, carta_mais_alta_da_sequencia = verificar_se_eh_sequencia(valores_das_cartas)

      # Agora identifica qual tipo de mão foi formada (ordem importa: do melhor pro pior)
      resultado = if eh_sequencia && todas_do_mesmo_naipe && carta_mais_alta_da_sequencia == 14
        # Royal Flush: sequência do 10 ao Ás, todas do mesmo naipe (A-K-Q-J-T♠)
        # Não precisa de desempatador pois é sempre A-K-Q-J-T
        { rank: :royal_flush, rank_value: 10, name: "Royal Flush", tie_breaker: [14] }
        
      elsif eh_sequencia && todas_do_mesmo_naipe
        # Straight Flush: sequência de 5 cartas do mesmo naipe (9-8-7-6-5♥)
        { rank: :straight_flush, rank_value: 9, name: "Straight Flush", tie_breaker: [carta_mais_alta_da_sequencia] }
        
      elsif contagem_de_valores.values.include?(4)
        # Four of a Kind (Quadra): 4 cartas iguais (K-K-K-K-7)
        valor_da_quadra = contagem_de_valores.find { |_valor, quantidade| quantidade == 4 }.first
        carta_sobrando = contagem_de_valores.find { |_valor, quantidade| quantidade == 1 }.first
        { 
          rank: :four_of_a_kind, 
          rank_value: 8, 
          name: "Four of a Kind",
          tie_breaker: [CARD_VALUES[valor_da_quadra], CARD_VALUES[carta_sobrando]]
        }
        
      elsif contagem_de_valores.values.sort == [2, 3]
        # Full House (Casa Cheia): 3 cartas iguais + 2 cartas iguais (Q-Q-Q-7-7)
        valor_da_trinca = contagem_de_valores.find { |_valor, quantidade| quantidade == 3 }.first
        valor_do_par = contagem_de_valores.find { |_valor, quantidade| quantidade == 2 }.first
        { 
          rank: :full_house, 
          rank_value: 7, 
          name: "Full House",
          tie_breaker: [CARD_VALUES[valor_da_trinca], CARD_VALUES[valor_do_par]]
        }
        
      elsif todas_do_mesmo_naipe
        # Flush: 5 cartas do mesmo naipe (A♠-J♠-8♠-4♠-2♠)
        valores_ordenados_decrescente = valores_das_cartas.map { |v| CARD_VALUES[v] }.sort.reverse
        { rank: :flush, rank_value: 6, name: "Flush", tie_breaker: valores_ordenados_decrescente }
        
      elsif eh_sequencia
        # Straight (Sequência): 5 cartas em ordem (9-8-7-6-5 de naipes diferentes)
        { rank: :straight, rank_value: 5, name: "Straight", tie_breaker: [carta_mais_alta_da_sequencia] }
        
      elsif contagem_de_valores.values.include?(3)
        # Three of a Kind (Trinca): 3 cartas iguais (8-8-8-K-2)
        valor_da_trinca = contagem_de_valores.find { |_valor, quantidade| quantidade == 3 }.first
        cartas_restantes = contagem_de_valores.select { |_valor, quantidade| quantidade == 1 }
                                               .keys.map { |v| CARD_VALUES[v] }.sort.reverse
        { 
          rank: :three_of_a_kind, 
          rank_value: 4, 
          name: "Three of a Kind",
          tie_breaker: [CARD_VALUES[valor_da_trinca]] + cartas_restantes
        }
        
      elsif contagem_de_valores.values.count(2) == 2
        # Two Pair (Dois Pares): 2 pares de cartas (J-J-5-5-A)
        valores_dos_pares = contagem_de_valores.select { |_valor, quantidade| quantidade == 2 }
                                               .keys.map { |v| CARD_VALUES[v] }.sort.reverse
        carta_sobrando = contagem_de_valores.find { |_valor, quantidade| quantidade == 1 }.first
        { 
          rank: :two_pair, 
          rank_value: 3, 
          name: "Two Pair",
          tie_breaker: valores_dos_pares + [CARD_VALUES[carta_sobrando]]
        }
        
      elsif contagem_de_valores.values.include?(2)
        # Pair (Par): 2 cartas iguais (9-9-A-K-3)
        valor_do_par = contagem_de_valores.find { |_valor, quantidade| quantidade == 2 }.first
        cartas_restantes = contagem_de_valores.select { |_valor, quantidade| quantidade == 1 }
                                               .keys.map { |v| CARD_VALUES[v] }.sort.reverse
        { 
          rank: :pair, 
          rank_value: 2, 
          name: "Pair",
          tie_breaker: [CARD_VALUES[valor_do_par]] + cartas_restantes
        }
        
      else
        # High Card (Carta Alta): não formou nada, vale apenas a carta mais alta
        valores_ordenados_decrescente = valores_das_cartas.map { |v| CARD_VALUES[v] }.sort.reverse
        { rank: :high_card, rank_value: 1, name: "High Card", tie_breaker: valores_ordenados_decrescente }
      end

      # Adiciona as 5 cartas que formaram essa mão
      resultado.merge(cards: cinco_cartas)
    end

    # Verifica se 5 cartas formam uma sequência (ex: 9-8-7-6-5)
    # @return [Array] [é_sequencia?, valor_da_carta_mais_alta]
    def self.verificar_se_eh_sequencia(valores_das_cartas)
      valores_numericos = valores_das_cartas.map { |valor| CARD_VALUES[valor] }.sort
      
      # Verifica se cada carta é exatamente 1 maior que a anterior
      # Exemplo: [5,6,7,8,9] → 6==5+1, 7==6+1, 8==7+1, 9==8+1 ✓
      eh_sequencia_normal = valores_numericos.each_cons(2).all? { |carta_atual, proxima_carta| 
        proxima_carta == carta_atual + 1 
      }
      
      # Caso especial: A-2-3-4-5 (chamado de "wheel" ou "roda")
      # O Ás pode valer 1 neste caso específico
      # if !eh_sequencia_normal && valores_numericos == [2, 3, 4, 5, 14]
      #   return [true, 5]  # É sequência, mas a carta "alta" é o 5 (Ás vale 1 aqui)
      # end

      [eh_sequencia_normal, valores_numericos.last]
    end
  end
end
