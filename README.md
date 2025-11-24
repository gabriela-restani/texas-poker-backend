# Texas Hold'em Poker - Backend API

API backend em Ruby on Rails para jogo de Texas Hold'em Poker com suporte a tempo real via WebSocket.

## 📋 Documentação

- [POKER_RULES.md](POKER_RULES.md) - Regras do poker e detalhes da implementação
- [TESTING_GUIDE.md](TESTING_GUIDE.md) - Guia completo para testes via HTTP e WebSocket
- [USAGE_EXAMPLES.md](USAGE_EXAMPLES.md) - Exemplos de uso da engine de poker

## 🚀 Setup

### Clone o repositório principal
```bash
git clone git@github.com:gabriela-restani/texas-poker.git
cd texas-poker
```

### Clone o backend
```bash
git clone git@github.com:gabriela-restani/texas-poker-backend.git
```

### Subindo a aplicação
```bash
docker compose up texas-poker-backend
```

Acesse em `http://localhost:3000` ou na porta configurada por você

## 🛠️ Melhorias Sugeridas

### Qualidade
- [ ] Adicionar cobertura de testes (RSpec + SimpleCov)
- [ ] Adicionar job de testes no GitHub Actions
- [ ] Documentação da API (Swagger/OpenAPI)

### Funcionalidades
- [ ] Permitir mais de um jogo por sala
- [ ] Timeout para jogadores inativos
- [ ] Melhoria no retorno de estado
- [ ] Autenticação de usuário, caso a informação do usuário se perca no front

### Segurança
- [ ] Autenticação (JWT)
- [ ] Autorização por sala
- [ ] Rate limiting

### DevOps
- [ ] Pipeline de deploy
- [ ] Monitoring
- [ ] Ambiente de staging

### Código
- [ ] Extrair configurações (blinds, timeouts)
- [ ] State Machine para fases do jogo
- [ ] Melhorar mensagens de erro

