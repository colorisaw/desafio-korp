# desafio-korp

Serviço HTTP em Go `http-server-projeto-korp`) com NGINX (proxy reverso), Prometheus e Grafana, provisionado via Ansible + Docker Compose.

## Requisitos de portas

Libere no host: **80**, **9090**, **3000**.

## Caminho recomendado (para Ubuntu / Debian / WSL2)

Não é necessário ter Docker nem Ansible instalados de antemão.

```bash
#1
git clone https://github.com/colorisaw/desafio-korp.git

#2
cd desafio-korp

#3
chmod +x bootstrap.sh

#4
./bootstrap.sh
```

## Caminho recomendado (para outros SOs)

### Windows

Use **WSL2 com Ubuntu**, clone o repositório **dentro do WSL** e rode o mesmo `./bootstrap.sh`.

### macOS (ou distros Linux que não sejam Ubuntu/Debian)

1. Instale [Docker Desktop]() (ou Engine + Compose)
2. Suba a stack:

```bash
git clone https://github.com/colorisaw/desafio-korp.git
cd desafio-korp
docker network create --driver bridge korp-network
docker compose up -d --build
```
> A rede precisa existir antes do Compose (`external: true` no `docker-compose.yml`)

## Como testar

### Via terminal

```bash
# Para acessar a app e/ou gerar tráfego
curl http://localhost/projeto-korp
#    Resposta esperada: {"nome":"Projeto Korp","horario":"<UTC>"}

# Para validar o status do health check
curl http://localhost/health
#    Resposta esperada: {"status":"ok"}
```

### Via navegador/browser

|URL|Descrição|
|--- |--- |
|<http://localhost/projeto-korp>| JSON do serviço|
|<http://localhost:9090/>|Prometheus (`Status > Targets` para visualizar dados)|
|<http://localhost:3000/>|Grafana (`admin / admin` para acessar)|

## Como parar o ambiente

```bash
docker compose down
docker network rm korp-network #opcional
```

