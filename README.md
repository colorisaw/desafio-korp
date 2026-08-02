# desafio-korp

Serviço HTTP em Go `http-server-projeto-korp`) com NGINX (proxy reverso), Prometheus e Grafana, provisionado via Ansible + Docker Compose.

## Sumário

- [Requisitos de portas](#requisitos-de-portas)
- [Setup (para Ubuntu / Debian / WSL2)](#setup-para-ubuntu--debian--wsl2)
- [Setup (para outros SOs)](#setup-para-outros-sos)
  - [Windows](#windows)
  - [macOS (ou distros Linux que não sejam Ubuntu/Debian)](#macos-ou-distros-linux-que-não-sejam-ubuntudebian)
- [Como testar](#como-testar)
  - [Via terminal](#via-terminal)
  - [Via navegador/browser](#via-navegadorbrowser)
- [Como parar o ambiente](#como-parar-o-ambiente)
- [Como acessar painéis do Grafana](#como-acessar-painéis-do-grafana)
  - [Acesso](#acesso)
  - [Abrir o dashboard](#abrir-o-dashboard)
  - [Painéis disponíveis](#painéis-disponíveis)
  - [Gerar tráfego para ver os gráficos](#gerar-tráfego-para-ver-os-gráficos)
  - [Simular indisponibilidade](#simular-indisponibilidade)
  - [Provisionamento (referência técnica)](#provisionamento-referência-técnica)
- [Como acessar dados do Prometheus](#como-acessar-dados-do-prometheus)

## Requisitos de portas

Libere no host: **80**, **9090**, **3000**.

## Setup (para Ubuntu / Debian / WSL2)

Não é necessário ter Docker nem Ansible instalados de antemão.

```bash
git clone https://github.com/colorisaw/desafio-korp.git
cd desafio-korp
chmod +x bootstrap.sh
./bootstrap.sh
```

## Setup (para outros SOs)

### Windows

Use **WSL2 com Ubuntu**, clone o repositório **dentro do WSL** e rode o mesmo `./bootstrap.sh`.

### macOS (ou distros Linux que não sejam Ubuntu/Debian)

1. Instale [Docker Desktop](https://docs.docker.com/desktop/setup/install/mac-install/) (ou Engine + Compose)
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

## Como acessar painéis do Grafana

O Grafana sobe automaticamente com a stack (Docker Compose / Ansible) e já vem com:

- datasource **Prometheus** (`http://prometheus:9090`)
- dashboard **Projeto Korp Application Status**

Não é necessário criar painéis manualmente após o provisionamento.

### Acesso
| Item | Valor |
|------|--------|
| URL | http://localhost:3000 |
| Usuário | `admin` |
| Senha | `admin` |

No primeiro login, o Grafana pode pedir para trocar a senha. Em ambiente de demonstração você pode pular ou definir uma nova.

### Abrir o dashboard

1. Acesse http://localhost:3000 e faça login.
2. No menu lateral, abra **Dashboards**.
3. Selecione **Projeto Korp Application Status**.

Os painéis já devem exibir dados (desde que o serviço e o Prometheus estejam no ar).

### Painéis disponíveis
| Painel | O que mostra | Métrica / query |
|--------|----------------|-----------------|
| **Requests rate** | Taxa de requisições no endpoint de negócio | `rate(http_requests_total[1m])` |
| **Total requests** | Volume de requisições nos últimos 5 minutos | `increase(http_requests_total[5m])` |
| **Service availability** | Disponibilidade do target no Prometheus (`1` = up, `0` = down) | `up{job="http-server-projeto-korp"}` |

> `http_requests_total` conta apenas chamadas a `/projeto-korp` (não inclui `/health` nem `/metrics`).

### Gerar tráfego para ver os gráficos
No terminal:
```bash
# algumas requisições ao serviço (via NGINX)
for i in $(seq 1 20); do curl -s http://localhost/projeto-korp >/dev/null; done
```

Aguarde alguns segundos (scrape do Prometheus ~15s) e atualize o dashboard no Grafana. Os painéis de volume/taxa devem reagir.

### Simular indisponibilidade

Para ver o painel **Service availability** ir a `0`:

```shell
docker compose stop http-server-projeto-korp
```

Espere ~15-30s e atualize o dashboard do Grafana. Depois, restaure:

```shell
docker compose start http-server-projeto-korp
```

### Provisionamento (referência técnica)

Os arquivos versionados no repo são carregados automaticamente pelo container:

```shell
monitoring/grafana/provisioning/
├── datasources/datasources.yml
└── dashboards/
    ├── dashboards.yml
    └── json/http-server-projeto-korp-dashboard.json
```

O volume no Compose monta esta pasta em `/etc/grafana/provisioning`. Por isso após `clone` + `bootstrap` ou `compose up`, basta abrir o link do Grafana para ver os painéis de monitoramento.

## Como acessar dados do Prometheus

A UI do Prometheus fica em <http://localhost:9090>.

- **Status > Targets**: o job `http-server-projeto-korp` deve estar **UP**.
- **Graph**: pode testar as mesmas queries utilizadas nos painéis.

