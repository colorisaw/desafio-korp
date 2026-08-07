# Arquitetura

Visão da arquitetura do **desafio-korp**: componentes, rede, fluxos de requisição e exposição de métricas.

## Diagrama lógico

```text
                    host (localhost)
                          |
          +---------------+---------------+
          |               |               |
        :80             :9090           :3000
          |               |               |
      [ nginx ]     [ prometheus ]   [ grafana ]
          |               |               |
          |         scrape /metrics       |
          |               |               |
          +-------> [ http-server-projeto-korp :8080 ]
                          |
                    (sem ports no host)

              rede Docker bridge: korp-network
              (criada pelo Ansible; external no Compose)
```

## Componentes

| Componente | Papel |
|------------|--------|
| **http-server-projeto-korp** | Serviço Go na porta **8080**. Não publica porta no host; só é alcançável pela rede Docker (e via NGINX). |
| **nginx** | Proxy reverso. Mapeia `host:80` → app`:8080`. Config em `nginx/http-server-projeto-korp.conf`, montada em `/etc/nginx/conf.d/`. |
| **prometheus** | Coleta métricas em `http://http-server-projeto-korp:8080/metrics` a cada 15s (`monitoring/prometheus.yml`). UI em `:9090`. |
| **grafana** | Visualização. Datasource e dashboard provisionados a partir de `monitoring/grafana/provisioning/`. UI em `:3000` (`admin`/`admin`). |
| **Ansible** | Provisiona Docker, rede `korp-network`, `docker compose up --build` e valida o endpoint. Entrada: `bootstrap.sh` → `ansible/playbook.yml`. |

## Rede

- Nome: `korp-network`
- Driver: `bridge`
- Criação: task Ansible (`community.docker.docker_network`)
- No Compose: `external: true` — a stack **reutiliza** a rede já existente em vez de criar outra com prefixo do projeto

DNS interno Docker: o hostname `http-server-projeto-korp` resolve para o container da app (nome do serviço / `container_name`).

## Endpoints da aplicação

| Path | Função | Instrumentado com CounterVec? |
|------|--------|-------------------------------|
| `GET /projeto-korp` | Negócio — JSON `{ nome, horario }` (UTC) | Sim |
| `GET /health` | Liveness / probe simples (`{"status":"ok"}`) | Não |
| `GET /error` | Simula 500 (demo de erro) | Sim |
| `GET /metrics` | Exposição Prometheus (`promhttp`) | N/A (handler do client) |

Fluxo típico do usuário:

```text
curl http://localhost/projeto-korp
  → NGINX :80
  → http-server-projeto-korp:8080/projeto-korp
```

Fluxo de métricas:

```text
Prometheus
  → GET http://http-server-projeto-korp:8080/metrics
  → séries (ex.: http_requests_total{method,handler,status})
  → Grafana consulta o Prometheus (URL interna http://prometheus:9090)
```

## Métricas da aplicação

Definidas em `main.go`:

- **`http_requests_total`** (`CounterVec`) — labels `method`, `handler`, `status`
- Middleware captura o status HTTP via wrapper de `ResponseWriter`
- Disponibilidade operacional no Prometheus também aparece como **`up`** (métrica nativa do scrape; não é definida no Go)

`/health` existe como endpoint dedicado de disponibilidade “rasa”; o scrape em `/metrics` + `up` cobre a visão do Prometheus. Detalhes das queries: [Queries dos dashboards](dashboard-queries.md).

## Estrutura de diretórios (infra)

```text
desafio-korp/
├── main.go / Dockerfile / go.mod
├── docker-compose.yml
├── nginx/http-server-projeto-korp.conf
├── monitoring/
│   ├── prometheus.yml
│   └── grafana/provisioning/
│       ├── datasources/
│       └── dashboards/
├── ansible/
├── bootstrap.sh
└── mock.sh
```

## Decisões de desenho (resumo)

1. **App sem `ports` no host** — acesso só via NGINX, como pedido no desafio.  
2. **Rede externa criada pelo Ansible** — deixa explícito o requisito de “criar a rede” e evita rede duplicada do Compose.  
3. **Observabilidade no padrão Prometheus** — pull em `/metrics`; Grafana só consome o Prometheus.  
4. **Provisioning do Grafana** — dashboard e datasource versionados (bônus do enunciado).  
5. **Um comando Ansible** (via `bootstrap.sh`) provisiona o ambiente no Linux/WSL.
