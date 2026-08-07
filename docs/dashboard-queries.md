# Escolha das queries dos dashboards

Este documento explica as queries PromQL do dashboard **Projeto Korp Application Status** (Grafana provisionado) e o raciocínio atrás de cada painel.

Arquivo do dashboard:  
`monitoring/grafana/provisioning/dashboards/json/http-server-projeto-korp-dashboard.json`

## Contexto de métricas

| Série | Origem | Uso |
|-------|--------|-----|
| `http_requests_total{method,handler,status}` | App (CounterVec) | Volume, taxa e razão de sucesso |
| `up{job="http-server-projeto-korp"}` | Prometheus (scrape) | Alvo está acessível? |

O desafio exige expor **volume de requisições** e **disponibilidade** no padrão Prometheus. O dashboard separa duas ideias de “disponibilidade”:

1. **Reachability** — o Prometheus consegue scrapar o alvo? (`up`)
2. **Request success ratio** — das requisições observadas, quantas não foram 5xx? (SLI orientado a requisição)

## Painéis e queries

### 1. Requests rate by status (business)

```promql
sum by (handler, status) (rate(http_requests_total[1m]))
  and on() (max(up{job="http-server-projeto-korp"}) == 1)
```

**Por quê**

- `rate(...[1m])` transforma o counter em taxa aproximada (req/s) na janela de 1 minuto — adequado para ver intensidade de tráfego.
- `sum by (handler, status)` mantém o corte por rota e código HTTP, permitindo distinguir negócio (`/projeto-korp`) de simulação (`/error`) e sucesso vs erro.
- O `and on() (max(up{...}) == 1)` só exibe a taxa enquanto o target está UP, evitando misturar “último valor stale” com um serviço já derrubado na demo.

**O que responde:** “Com que ritmo as requisições estão chegando, por handler e status?”

---

### 2. Request volume 5m (business)

```promql
sum(increase(http_requests_total[5m]))
  and on() (max(up{job="http-server-projeto-korp"}) == 1)
```

**Por quê**

- `increase(...[5m])` estima quantas requisições ocorreram nos últimos 5 minutos (ainda sobre um counter).
- `sum(...)` agrega todos os labels para um número único de volume recente — leitura rápida no dashboard.

**O que responde:** “Qual foi o volume aproximado de requisições na janela recente?”

> Em evolução SRE, o ideal é filtrar `handler="/projeto-korp"` nas SLIs de negócio para não misturar `/error`. Enquanto o painel ainda agrega todos os handlers instrumentados, é preciso interpretar o volume com isso em mente.

---

### 3. Target reachability (`up`)

```promql
up{job="http-server-projeto-korp"}
```

**Por quê**

- `up` é a métrica padrão do Prometheus por target de scrape: `1` = último scrape ok, `0` = falhou.
- Quando o container da app para, esta série vai a `0` após o intervalo de scrape — sinal claro de indisponibilidade do ponto de vista do monitoramento.
- Complementa o endpoint dedicado `GET /health` (checagem HTTP humana/LB), sem substituí-lo.

**O que responde:** “O Prometheus enxerga o serviço agora?”

---

### 4. Request success ratio (SLO) %

```promql
(
  sum(rate(http_requests_total{status!~"5.."}[5m]))
  /
  sum(rate(http_requests_total[5m]))
) * 100
  and on() (max(up{job="http-server-projeto-korp"}) == 1)
```

**Por quê**

- Para serviços HTTP, um SLI clássico de availability é a **proporção de requisições bem-sucedidas** (aqui: status que não é 5xx).
- `status!~"5.."` exclui erros de servidor; 2xx/3xx/4xx entram no numerador (4xx costumam ser atribuídos ao cliente).
- Multiplicar por 100 facilita leitura em porcentagem no Grafana.
- O filtro `up == 1` evita plotar razão enganosa quando não há scrape saudável.

**O que responde:** “Das requisições medidas, que % não resultou em erro 5xx?”

É **diferente** de `up`: o processo pode estar UP e ainda assim ter success ratio baixo (ex.: muita carga em `/error` ou falhas reais no app).

---

## Padrão transversal: `and on() (max(up) == 1)`

Usado nos painéis derivados do counter para:

- Evitar exibir séries “fantasma” logo após derrubar o serviço na demonstração
- Deixar o painel de `up` como lugar explícito do estado DOWN

Trade-off: com o target down, rate/volume/ratio tendem a **sumir** do gráfico em vez de ir a zero. Para operação 24/7, muitas equipes preferem não anular as séries e destacar só o painel `up`; no contexto do desafio/demo, o recorte facilita a narrativa.

## Relação com o enunciado

| Requisito do PDF | Como o dashboard cobre |
|------------------|-------------------------|
| Volume de requisições | Painéis de `rate` e `increase` sobre `http_requests_total` |
| Disponibilidade | `up` (scrape) + success ratio (comportamento das reqs) + `/health` na app |
| Padrão Prometheus | Métricas em `/metrics`; Grafana só lê o Prometheus |
| Analisar comportamento | Taxa, volume, reachability e razão de sucesso juntos |

## Como validar as queries manualmente

1. Suba a stack e rode [`./mock.sh`](mock-traffic.md).
2. Em http://localhost:9090 → **Graph**, cole cada `expr` acima.
3. Confira as mesmas curvas no Grafana (datasource provisionado: `http://prometheus:9090`).
