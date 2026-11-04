#!/usr/bin/env bash

# Interrompe em caso de erro (comando falho, variável não definida ou falha em pipe)
set -euo pipefail

# Evita prompts interativos durante a instalação do apt
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a

# Repositório do projeto (pode ser sobrescrito pelo Vagrantfile / variável de ambiente)
REPO_URL="${TOGGLE_REPO_URL:-https://github.com/dougls/toggle-master-monolith.git}"
TMP_CLONE_DIR="/tmp/toggle-master-clone"
APP_DIR="/var/www/toggle-master-monolith"

# Repete um comando em caso de falha (ex.: instabilidade de rede da VM ao baixar
# pacotes pip/imagens durante o build). Uso: retry <tentativas> <comando...>
retry() {
    local max="$1"
    shift
    local i
    for i in $(seq 1 "$max"); do
        if "$@"; then
            return 0
        fi
        echo "Tentativa $i/$max falhou: $*"
        if [ "$i" -lt "$max" ]; then
            echo "Aguardando 15s antes de tentar novamente..."
            sleep 15
        fi
    done
    return 1
}

echo "=== [1/6] Atualizando pacotes do sistema ==="
sudo apt-get update -y
sudo apt-get upgrade -y

echo "=== [2/6] Instalando dependências básicas e Git ==="
sudo apt-get install -y \
    curl \
    git \
    jq \
    netcat-openbsd \
    unzip \
    ca-certificates \
    gnupg \
    lsb-release

echo "=== [3/6] Instalando Docker Engine e Docker Compose plugin ==="
if ! command -v docker &> /dev/null; then
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
      | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update -y
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
else
    echo "Docker já instalado, prosseguindo..."
fi

# Garante que o serviço do Docker esteja habilitado no boot e em execução
sudo systemctl enable --now docker

# Permite ao usuário vagrant rodar "docker"/"docker compose" sem sudo
# (efetivo a partir da próxima sessão SSH, ex.: um novo "vagrant ssh")
sudo usermod -aG docker vagrant

# Shim de compatibilidade: o pacote moderno instala apenas o plugin
# "docker compose" (sem hífen), mas o README do projeto ainda cita o comando
# clássico "docker-compose up --build" (com hífen). Com o shim, os dois
# formatos funcionam dentro da VM.
if ! command -v docker-compose &> /dev/null; then
    echo "Criando shim de compatibilidade: docker-compose -> docker compose..."
    sudo tee /usr/local/bin/docker-compose > /dev/null <<'EOF'
#!/usr/bin/env bash
exec docker compose "$@"
EOF
    sudo chmod +x /usr/local/bin/docker-compose
fi

echo "=== [4/6] Clonando repositório do projeto (ToggleMaster - monolito) ==="

# Reprovisionamento: se já existe uma instância anterior, derruba os containers
# antes de apagar o diretório. Os VOLUMES são preservados (os dados do
# PostgreSQL ficam no volume nomeado "postgres_data"; para zerar o banco use
# "docker compose down -v" dentro de $APP_DIR).
if [ -f "$APP_DIR/docker-compose.yaml" ]; then
    echo "Instância anterior encontrada: derrubando containers antes de recriar..."
    (cd "$APP_DIR" && sudo docker compose down --remove-orphans) || true
fi

if [ -d "$APP_DIR" ]; then
    echo "Limpando diretório antigo $APP_DIR..."
    sudo rm -rf "$APP_DIR"
fi

sudo mkdir -p /var/www
sudo rm -rf "$TMP_CLONE_DIR"

echo "Clonando $REPO_URL ..."
sudo git clone --depth 1 "$REPO_URL" "$TMP_CLONE_DIR"

# Valida que o repositório tem a estrutura esperada (app.py + arquivos Docker)
for f in app.py Dockerfile docker-compose.yaml entrypoint.sh requirements.txt; do
    if [ ! -f "$TMP_CLONE_DIR/$f" ]; then
        echo "ERRO: arquivo '$f' não encontrado no repositório clonado (a estrutura do projeto mudou?)."
        exit 1
    fi
done

# Registra o commit exato utilizado (rastreabilidade do laboratório)
COMMIT="$(sudo git -C "$TMP_CLONE_DIR" log -1 --format='%h - %s (%ad)' --date=short)"

# Mantém o diretório .git (permite "git log", "git status" e "git pull" na VM)
sudo mv "$TMP_CLONE_DIR" "$APP_DIR"
sudo chown -R vagrant:vagrant "$APP_DIR"

echo "Repositório disponível em $APP_DIR"
echo "Commit em uso: $COMMIT"

echo "=== [5/6] Aplicando ajustes de ambiente (sem alterar o código do projeto) ==="

# Política de restart: o docker-compose.yaml do projeto não define "restart".
# O Compose mescla automaticamente o docker-compose.override.yaml, então os
# ajustes ficam em um arquivo separado, sem tocar nos arquivos versionados.
# Com "unless-stopped", após "vagrant reload" os containers voltam sozinhos.
sudo tee "$APP_DIR/docker-compose.override.yaml" > /dev/null <<'OVERRIDE_EOF'
services:
  app:
    restart: unless-stopped
  db:
    restart: unless-stopped
OVERRIDE_EOF

sudo chown vagrant:vagrant "$APP_DIR/docker-compose.override.yaml"

# Confere se o Compose realmente mesclou o override (falha cedo se não mesclou)
RESTART_COUNT="$( (cd "$APP_DIR" && sudo docker compose config) | grep -c 'restart: unless-stopped' || true)"
if [ "$RESTART_COUNT" -ne 2 ]; then
    echo "ERRO: o docker-compose.override.yaml não foi mesclado (esperado 2 serviços com restart, encontrado $RESTART_COUNT)."
    exit 1
fi
echo "Override aplicado: app e db com restart 'unless-stopped'."

echo "=== [6/6] Subindo a aplicação via Docker Compose (app + PostgreSQL) ==="
cd "$APP_DIR"

# Build da imagem da aplicação (python:3.9-slim + dependências + entrypoint) e
# subida dos 2 containers: "db" (postgres:13) e "app" (Gunicorn na porta 5000).
# O entrypoint.sh do app aguarda o banco ficar pronto (pg_isready) e executa
# "flask init-db" para criar a tabela "flags" antes de iniciar o Gunicorn.
# Falhas de rede (ex.: "ReadTimeoutError" do pip) são transitórias: as camadas já
# concluídas ficam em cache, então cada nova tentativa retoma de onde parou.
retry 4 sudo docker compose build || {
    echo "ERRO: o build da imagem falhou após 4 tentativas (verifique a internet da VM)."
    echo "Tente novamente com: vagrant provision"
    exit 1
}
retry 3 sudo docker compose up -d || {
    echo "ERRO: não foi possível subir os containers após 3 tentativas."
    echo "Verifique: cd $APP_DIR && docker compose logs"
    exit 1
}

echo "Aguardando a aplicação responder em /health..."
APP_OK="nao"
for _ in $(seq 1 45); do
    if curl -sf http://localhost:5000/health > /dev/null; then
        echo "Aplicação respondendo em /health!"
        APP_OK="sim"
        break
    fi
    sleep 2
done

if [ "$APP_OK" = "nao" ]; then
    echo "Aviso: a aplicação ainda não respondeu após 90s."
    echo "Verifique dentro da VM com: cd $APP_DIR && docker compose ps && docker compose logs"
else
    # /health não consulta o banco; GET /flags só retorna 200 se a conexão com o
    # PostgreSQL e a tabela "flags" (criada pelo init-db) estiverem funcionando.
    if curl -sf http://localhost:5000/flags > /dev/null; then
        echo "Banco OK: GET /flags respondeu 200 (conexão com o PostgreSQL e tabela 'flags' funcionando)."
    else
        echo "Aviso: GET /flags falhou. Verifique o banco: docker compose logs db app"
    fi
fi

echo ""
sudo docker compose ps

echo ""
echo "=== Provisionamento do ToggleMaster (Monolito) concluído com sucesso! ==="
echo "Local do projeto: $APP_DIR"
echo "Commit em uso:    $COMMIT"
echo "Serviços: app (Flask + Gunicorn, porta 5000) e db (PostgreSQL 13, rede interna do Compose)"
echo "Acesso: http://localhost:5000/health (host) ou http://192.168.56.200:5000/health (rede privada)"
echo "Gerencie com: cd $APP_DIR && docker compose [ps|logs -f|restart app|stop|up -d|down]"
