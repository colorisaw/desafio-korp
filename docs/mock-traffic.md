# Geração de tráfego (`mock.sh`)

O script `mock.sh` gera requisições HTTP contínuas contra a stack já em execução, para popular os painéis do Grafana sem precisar abrir vários terminais.

## Pré-requisito

Ambiente no ar (via `[bootstrap.sh](local-setup.md)` ou `docker compose`).

## O que o script faz

Em um único processo, sobem **três geradores em background**:


| Destino             | Frequência             | Objetivo                                                    |
| ------------------- | ---------------------- | ----------------------------------------------------------- |
| `GET /projeto-korp` | ~2 req/s (`sleep 0.5`) | Tráfego de negócio (volume / rate / success ratio)          |
| `GET /health`       | 1 req / 10s            | Probe de health (não entra no counter instrumentado da app) |
| `GET /error`        | 1 req / 90s            | Simula 5xx para contrastar com o endpoint de negócio        |


Por padrão o script roda por **300 segundos (5 minutos)** e encerra sozinho. `Ctrl+C` também interrompe e limpa os processos filhos.

## Como executar

Na raiz do repositório:

```bash
chmod +x mock.sh
./mock.sh
```



### Variáveis de ambiente (opcional)


| Variável   | Padrão             | Descrição                                            |
| ---------- | ------------------ | ---------------------------------------------------- |
| `BASE_URL` | `http://localhost` | Base das URLs (tráfego passa pelo NGINX na porta 80) |
| `DURATION` | `300`              | Duração em **segundos**                              |


Exemplos:

```bash
# 10 minutos de tráfego
DURATION=600 ./mock.sh

# outro host/porta
BASE_URL=http://127.0.0.1 DURATION=120 ./mock.sh
```



## Depois de rodar

1. Aguarde alguns scrapes do Prometheus (~15s cada).
2. Abra [http://localhost:3000](http://localhost:3000) → dashboard **Projeto Korp Application Status**.
3. Os painéis de rate/volume/success ratio devem reagir ao tráfego de `/projeto-korp`.



## Simular indisponibilidade (manual)

O `mock.sh` não derruba o serviço. Para ver `up == 0`:

```bash
### Simula a aplicação fora de serviço:
docker compose stop http-server-projeto-korp # aguarde ~15–30s e atualize o Grafana. 
docker compose start http-server-projeto-korp # retoma o funcionamento da app.

### Simula perda de comunicação do Prometheus:
docker compose stop prometheus # aguarde ~15–30s e atualize o Grafana.
docker compose start prometheus # retoma o funcionamento do Prometheus
```



## Observações

- Falhas de `curl` (app parada) não encerram o script (`|| true` nos loops).
- `/error` serve para demonstrar 5xx no path simulado; as SLIs de negócio no dashboard devem focar em `/projeto-korp` — veja [Queries dos dashboards](dashboard-queries.md).

