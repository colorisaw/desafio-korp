#!/usr/bin/env bash
# Bootstrap Ubuntu/Debian ou WSL2

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="${ROOT_DIR}/ansible"

echo "==> Projeto Korp — bootstrap"
echo "    Diretório: ${ROOT_DIR}"

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "Este script é para Ubuntu/Debian ou WSL2 (Linux)."
  echo "No macOS/Windows nativo, consulte docs/local-setup.md."
  exit 1
fi

if [[ ! -f /etc/os-release ]] || ! grep -Eqi 'ubuntu|debian' /etc/os-release; then
  echo "Aviso: playbook usa apt (Debian/Ubuntu). Outras distros podem falhar."
fi

if ! command -v sudo >/dev/null 2>&1; then
  echo "sudo é necessário para instalar pacotes e gerenciar o Docker."
  exit 1
fi

echo "==> Garantindo Ansible..."
if ! command -v ansible-playbook >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y ansible
else
  echo "    Ansible já instalado: $(ansible-playbook --version | head -1)"
fi

echo "==> Instalando coleção community.docker..."
ansible-galaxy collection install community.docker

echo "==> Executando playbook..."
cd "${ANSIBLE_DIR}"
ansible-playbook playbook.yml -K

echo
echo "==> Pronto."
echo "    App:         http://localhost/projeto-korp"
echo "    Prometheus:  http://localhost:9090"
echo "    Grafana:     http://localhost:3000  (admin / admin)"
echo
echo "    Teste/Gerar tráfego manualmete: curl http://localhost/projeto-korp"
echo "    Teste/Gerar tráfego automatizado: ./mock.sh"