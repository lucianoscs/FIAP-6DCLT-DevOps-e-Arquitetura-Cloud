#!/usr/bin/env bash

# Interrompe a execução em caso de erro
set -e

# Evita prompts interativos do apt/needrestart durante o provisionamento automatizado
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a

echo "=== [1/7] Atualizando pacotes do sistema ==="
sudo apt-get update -y
sudo apt-get upgrade -y

echo "=== [2/7] Instalando dependências básicas ==="
sudo apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    git \
    unzip \
    build-essential

echo "=== [3/7] Instalando Docker e Docker Compose ==="
if ! command -v docker &> /dev/null; then
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

    sudo apt-get update -y
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

    # Adiciona usuário vagrant ao grupo docker
    sudo usermod -aG docker vagrant
else
    echo "Docker já instalado, pulando etapa."
fi

echo "=== [4/7] Instalando Ambientes de Execução (Node.js & Python) ==="
if ! command -v node &> /dev/null; then
    # Node.js LTS v20
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    sudo apt-get install -y nodejs

    # Atualiza o npm dentro da série v10 (garante compatibilidade total com Node.js 20)
    sudo npm install -g npm@10
else
    echo "Node.js já instalado, pulando etapa."
fi

# Python 3 e Pip
sudo apt-get install -y python3 python3-pip python3-venv

echo "=== [5/7] Clonando o repositório e instalando dependências (npm install) ==="
APP_DIR="/var/www/sistema-investimentos"
TMP_CLONE_DIR="/tmp/dclt-repo"

if [ ! -d "$APP_DIR" ]; then
    sudo mkdir -p /var/www
    sudo rm -rf "$TMP_CLONE_DIR"

    # Clone raso para otimização de tempo e disco
    sudo git clone --depth 1 https://github.com/FIAP/DCLT-arquiteturas.git "$TMP_CLONE_DIR"

    # Copia o conteúdo da aplicação e inclui a pasta .git no diretório do projeto
    # OBS: como o .git pertence ao monorepo inteiro e só a subpasta é copiada,
    # comandos como "git log -1" funcionam normalmente, mas "git status"/"git diff"
    # podem listar como "removidos" os demais projetos do monorepo que não foram
    # copiados. Isso é esperado e não afeta a aplicação nem o npm install.
    sudo cp -r "$TMP_CLONE_DIR/sistema-investimentos/." "$APP_DIR/"
    sudo cp -r "$TMP_CLONE_DIR/.git" "$APP_DIR/"
    sudo rm -rf "$TMP_CLONE_DIR"

    sudo chown -R vagrant:vagrant "$APP_DIR"
    echo "Projeto clonado com sucesso em: $APP_DIR"
else
    echo "Diretório do projeto já existe em $APP_DIR."
fi

# Instalando dependências Node.js no diretório do projeto
echo "Instalando dependências do projeto com npm install..."
cd "$APP_DIR"
sudo -u vagrant npm install --no-fund

echo "=== [6/7] Ajustando docker-compose.yml (autenticação do PostgreSQL) ==="
# AJUSTE (automatiza o antigo passo manual de edição via nano):
# o repositório traz "POSTGRES_HOST_AUTH_METHOD: trust", que desativa a exigência
# de senha no Postgres e impede a autenticação correta via Adminer. Comentamos essa
# linha automaticamente a cada provisionamento, sem precisar editar o arquivo à mão.
COMPOSE_FILE="$APP_DIR/docker-compose.yml"
if [ -f "$COMPOSE_FILE" ]; then
    if grep -Eq '^\s*POSTGRES_HOST_AUTH_METHOD:\s*trust' "$COMPOSE_FILE"; then
        sudo sed -i -E 's/^(\s*)POSTGRES_HOST_AUTH_METHOD:\s*trust/\1# POSTGRES_HOST_AUTH_METHOD: trust  # desativado automaticamente pelo provisionamento/' "$COMPOSE_FILE"
        echo "Linha POSTGRES_HOST_AUTH_METHOD: trust comentada em docker-compose.yml."
    else
        echo "docker-compose.yml já está ajustado (ou não usa POSTGRES_HOST_AUTH_METHOD: trust)."
    fi
else
    echo "AVISO: docker-compose.yml não encontrado em $APP_DIR — pulando este ajuste."
fi

echo "=== [7/7] Aplicando correções de segurança (npm audit fix) ==="
sudo -u vagrant npm audit fix || true

# --------------------------------------------------------------------------
# OPCIONAL: subir a stack automaticamente ao final do provisionamento.
# Deixado comentado por padrão para manter o comportamento já validado
# manualmente (docker compose up -d executado como Passo 10 do guia de
# validação). Para tornar o ambiente 100% "turnkey", descomente as linhas
# abaixo:
#
# if [ -f "$COMPOSE_FILE" ]; then
#     echo "Subindo os containers da aplicação (docker compose up -d)..."
#     cd "$APP_DIR"
#     sudo docker compose up -d
# fi
# --------------------------------------------------------------------------

echo "=== Provisionamento concluído com sucesso! ==="
echo ""
echo "Próximos passos manuais (ver Guia de Validação do Ambiente Monolítico):"
echo "  1) vagrant ssh"
echo "  2) cd /var/www/sistema-investimentos && docker compose up -d"
echo "  3) Aplicação Web:  http://192.168.56.75:3000"
echo "     Adminer:        http://192.168.56.75:8080  (usuário: admin / senha: admin123 / banco: sistema_investimentos)"
echo "     PostgreSQL:     192.168.56.75:5432"
