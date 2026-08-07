# desafio-korp

Projeto criado para processo seletivo com o objetivo de avaliar habilidades em desenvolvimento backend (Go), containers (Docker/Compose), redes, monitoramento (Prometheus/Grafana) e automação (Ansible) em ambiente Linux.

## Proposta

Construir o serviço HTTP `http-server-projeto-korp` e a infraestrutura necessária para executá-lo de ponta a ponta em containers: proxy reverso com NGINX, observabilidade com Prometheus e Grafana, e provisionamento automatizado do ambiente via Ansible.

## Requisitos (resumo)

| Parte | Escopo |
|-------|--------|
| **1 — Serviço e ambiente** | API Go na porta `8080` com `GET /projeto-korp` (JSON com nome e horário UTC); Dockerfile; rede Docker bridge; Compose com app (sem expor porta no host) + NGINX (`80:80`, proxy reverso); validação via `curl http://localhost/projeto-korp`. |
| **2 — Observabilidade** | Métricas de **disponibilidade** e **volume de requisições** no padrão Prometheus; containers Prometheus e Grafana; dashboard para analisar o comportamento do serviço (provisionamento do Grafana é bônus). |
| **3 — Ansible** | Playbook único que instala Docker, cria a rede, faz build/sobe a stack (app, NGINX, monitoramento) e valida o endpoint HTTP exibindo a resposta no console. |

## Documentação

| Documento | Conteúdo |
|-----------|----------|
| [Execução local (`bootstrap.sh`)](docs/local-setup.md) | Como subir o ambiente (Ubuntu/Debian/WSL2 e alternativas). |
| [Geração de tráfego (`mock.sh`)](docs/mock-traffic.md) | Como popular os painéis do Grafana com tráfego simulado. |
| [Arquitetura](docs/architecture.md) | Visão dos componentes, rede, fluxos HTTP e métricas. |
| [Queries dos dashboards](docs/dashboard-queries.md) | Motivo das queries PromQL usadas no Grafana. |

## Stack (visão rápida)

- **App:** Go — `http-server-projeto-korp`
- **Proxy:** NGINX
- **Métricas:** Prometheus + Grafana (provisionados)
- **Automação:** Ansible + `bootstrap.sh`
