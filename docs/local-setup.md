# Execução local

Guia para subir em ambiente local.

## Portas

É necessário liberar no host: **80**, **9090** e **3000**.

## Caminho recomendado (Ubuntu / Debian / WSL2)

Não é obrigatório ter Docker nem Ansible instalados de antemão. O `bootstrap.sh` instala o Ansible (se faltar), a coleção `community.docker` e executa o playbook.

O playbook, por sua vez:

1. Instala Docker Engine + plugin Compose (via repositório oficial)
2. Cria a rede Docker `korp-network`
3. Faz build e sobe a stack com `docker compose`
4. Valida `GET /projeto-korp` e imprime o JSON no console

### Passos

```bash
git clone https://github.com/colorisaw/desafio-korp.git
cd desafio-korp
chmod +x bootstrap.sh
./bootstrap.sh
```

O playbook usa `become: true` (sudo). O bootstrap chama o Ansible com `-K`, então será pedida a **senha do seu usuário Linux** (a mesma do `sudo`), não a senha do Grafana.

### Equivalente manual

```bash
cd ansible
ansible-playbook playbook.yml -K
```

### Windows

Use **WSL2 com Ubuntu**, clone o repositório **dentro do WSL** e execute o mesmo `./bootstrap.sh`.

## Alternativa (macOS ou Linux sem o fluxo Ansible)

1. Instale [Docker Desktop](https://docs.docker.com/desktop/) (ou Docker Engine + Compose).
2. Suba a stack:

```bash
git clone https://github.com/colorisaw/desafio-korp.git
cd desafio-korp
docker network create --driver bridge korp-network
docker compose up -d --build
```

> A rede precisa existir **antes** do Compose: no `docker-compose.yml` a rede `korp-network` está como `external: true` (ela é criada pelo Ansible no fluxo principal).

## Como testar

### Terminal

```bash
curl http://localhost/projeto-korp
# Esperado: {"nome":"Projeto Korp","horario":"<UTC>"}

curl http://localhost/health
# Esperado: {"status":"ok"}
```

Para gerar tráfego contínuo e visualizar o Grafana, veja [Geração de tráfego](mock-traffic.md).

### Navegador

| URL | Descrição |
|-----|-----------|
| http://localhost/projeto-korp | JSON do serviço |
| http://localhost:9090 | Prometheus (`Status` → `Targets`) |
| http://localhost:3000 | Grafana (`admin` / `admin`) |

No Grafana:

1. Faça login (`admin` / `admin`; no primeiro acesso pode pedir troca de senha).
2. Abra **Dashboards** → **Projeto Korp Application Status**.

Datasource e dashboard já vêm provisionados pelos arquivos em `monitoring/grafana/provisioning/`.

## Parar o ambiente

```bash
docker compose down
docker network rm korp-network   # opcional
```

## Estrutura relevante

```text
├── ansible/           # playbook de provisionamento
├── bootstrap.sh       # entrada única no Linux/WSL
├── docker-compose.yml
├── nginx/
├── monitoring/
└── mock.sh            # tráfego simulado (doc separada)
```
