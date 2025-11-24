## Configurando o projeto em dev

### Clone o repositório `texas-poker`
O repositório `texas-poker` contém a configuração do docker-compose e as envs necessárias para subir local

- SSH:
```bash
git clone git@github.com:gabriela-restani/texas-poker.git
```

- HTTPS:
```bash
git clone https://github.com/gabriela-restani/texas-poker.git
```

### Clone o backend e o frontend dentro de texas-poker
Dentro do repositório `texas-poker`, clone o backend:

- SSH
```bash
git clone git@github.com:gabriela-restani/texas-poker-backend.git
```

### Subindo a aplicação
Dentro do repositório `texas-poker`, execute:

```bash
docker compose up texas-poker-backend
```

Esse comando vai subir o backend, banco de dados postgres e o redis.

Após subir o projeto, basta acessar `http://localhost:3050` ou a porta configurada nas envs.

