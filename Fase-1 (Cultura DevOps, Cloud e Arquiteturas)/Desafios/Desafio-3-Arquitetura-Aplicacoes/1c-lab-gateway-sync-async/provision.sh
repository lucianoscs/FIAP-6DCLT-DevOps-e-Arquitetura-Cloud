#!/usr/bin/env bash

# Interrompe em caso de erro
set -e

# Evita prompts interativos durante a instalação do apt
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a

BASE_DIR="/var/www/aula4"
GATEWAY_DIR="$BASE_DIR/api-gateway"
SYNC_DIR="$BASE_DIR/comunicacao-sync"
ASYNC_DIR="$BASE_DIR/comunicacao-async"
TMP_CLONE_DIR="/tmp/dclt-repo"

echo "=== [1/8] Atualizando pacotes do sistema ==="
sudo apt-get update -y
sudo apt-get upgrade -y

echo "=== [2/8] Instalando dependências básicas e Git ==="
sudo apt-get install -y \
    curl \
    git \
    build-essential \
    unzip \
    ca-certificates \
    gnupg \
    lsb-release \
    jq \
    netcat-openbsd

# jq: usado no Guia de Validação (Passo 10) para formatar as respostas JSON
# do API Gateway ("curl ... | jq"). netcat-openbsd: fornece o comando "nc",
# usado nos testes de porta dos Passos 9, 12 e 16 — nenhum dos dois vem
# pré-instalado na imagem base ubuntu/jammy64.

echo "=== [3/8] Instalando Docker Engine e Docker Compose plugin (necessário para o RabbitMQ do Laboratório 5) ==="
if ! command -v docker &> /dev/null; then
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
      | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update -y
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
else
    echo "Docker já instalado, prosseguindo..."
fi
sudo usermod -aG docker vagrant

# Shim de compatibilidade docker-compose -> docker compose (alguns scripts
# legados ainda chamam o binário clássico com hífen)
if ! command -v docker-compose &> /dev/null; then
    sudo tee /usr/local/bin/docker-compose > /dev/null <<'EOF'
#!/usr/bin/env bash
exec docker compose "$@"
EOF
    sudo chmod +x /usr/local/bin/docker-compose
fi

echo "=== [4/8] Instalando Node.js v20 LTS e PM2 ==="
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    sudo apt-get install -y nodejs
    sudo npm install -g npm@10 pm2
else
    echo "Node.js já instalado, garantindo que o PM2 esteja presente..."
    sudo npm install -g pm2
fi

echo "=== [5/8] Clonando repositório oficial e copiando os 3 laboratórios da Aula 4 ==="
sudo rm -rf "$TMP_CLONE_DIR"
echo "Clonando repositório FIAP-DCLT-arquiteturas..."
sudo git clone --depth 1 https://github.com/FIAP/FIAP-DCLT-arquiteturas.git "$TMP_CLONE_DIR"

sudo mkdir -p "$BASE_DIR"
sudo rm -rf "$GATEWAY_DIR" "$SYNC_DIR" "$ASYNC_DIR"

copy_lab () {
    local src="$1" dst="$2" label="$3"
    if [ -d "$TMP_CLONE_DIR/$src" ]; then
        sudo cp -r "$TMP_CLONE_DIR/$src" "$dst"
        echo "Laboratório '$label' copiado com sucesso para $dst"
    else
        echo "ERRO: pasta '$src' não encontrada no repositório (laboratório '$label')."
        exit 1
    fi
}

copy_lab "aula4/api-gateway" "$GATEWAY_DIR" "API Gateway com Microsserviços"
copy_lab "aula4/comunicacao-sync" "$SYNC_DIR" "Comunicação Síncrona"
copy_lab "aula4/comunicacao-async" "$ASYNC_DIR" "Comunicação Assíncrona"

sudo rm -rf "$TMP_CLONE_DIR"
sudo chown -R vagrant:vagrant "$BASE_DIR"

echo "=== [6/8] Instalando dependências npm nos 3 laboratórios ==="
for dir in "$GATEWAY_DIR" "$SYNC_DIR" "$ASYNC_DIR"; do
    echo "--- npm install em $dir ---"
    (cd "$dir" && sudo -u vagrant npm install --no-fund)
done

# Registra os scripts npm disponíveis em cada projeto (NPM_SCRIPTS.txt), usado
# no Guia de Validação (Passo 15). No Laboratório 5 os scripts são "setup"
# (declara as filas), "produtor" e "consumidor".
for dir in "$GATEWAY_DIR" "$SYNC_DIR" "$ASYNC_DIR"; do
    (cd "$dir" && npm run 2>&1 | sudo tee "$dir/NPM_SCRIPTS.txt" > /dev/null) || true
done

echo "=== [7/8] Subindo o RabbitMQ (Laboratório 5 - Comunicação Assíncrona) via Docker ==="
if [ ! "$(sudo docker ps -aq -f name=^rabbitmq$)" ]; then
    sudo docker run -d --name rabbitmq \
        --restart unless-stopped \
        -p 5672:5672 \
        -p 15672:15672 \
        rabbitmq:3-management
else
    echo "Container 'rabbitmq' já existe, garantindo que está em execução..."
    sudo docker start rabbitmq || true
fi

echo "Aguardando o RabbitMQ aceitar conexões na porta 5672..."
for i in $(seq 1 30); do
    if (echo > /dev/tcp/127.0.0.1/5672) 2>/dev/null; then
        echo "RabbitMQ pronto!"
        break
    fi
    sleep 2
done

echo "=== [8/8] Iniciando os processos Node.js via PM2 ==="
sudo -u vagrant pm2 delete all 2>/dev/null || true

# Laboratório 3 - API Gateway com Microsserviços
# Portas conforme README (aula4/api-gateway): usuarios=6001, produtos=6002, pedidos=6003, gateway=8080
sudo -u vagrant pm2 start "$GATEWAY_DIR/servicos/usuarios.js" --name ms-usuarios
sudo -u vagrant pm2 start "$GATEWAY_DIR/servicos/produtos.js" --name ms-produtos
sudo -u vagrant pm2 start "$GATEWAY_DIR/servicos/pedidos.js" --name ms-pedidos
sudo -u vagrant pm2 start "$GATEWAY_DIR/gateway.js" --name api-gateway

# Laboratório 4 - Comunicação Síncrona (porta 5003)
# Apenas o servidor sobe automaticamente; o cliente.js é um script de
# demonstração pontual, executado manualmente (ver Guia de Validação).
sudo -u vagrant pm2 start "$SYNC_DIR/servidor.js" --name sync-servidor

# Laboratório 5 - Comunicação Assíncrona: produtor e consumidor NÃO sobem
# automaticamente, porque são demonstrações interativas executadas em dois
# terminais ("npm run setup", depois "npm run produtor" e "npm run consumidor")
# - ver Guia de Validação, Passo 18.

# Registra o PM2 como serviço do systemd para o usuário vagrant, para que os
# processos voltem sozinhos após "vagrant reload" ou reinício da VM
sudo env PATH="$PATH:/usr/bin" /usr/lib/node_modules/pm2/bin/pm2 startup systemd -u vagrant --hp /home/vagrant \
    > /tmp/pm2-startup.log 2>&1 || echo "Aviso: não foi possível registrar pm2 startup (verifique /tmp/pm2-startup.log)"

sudo -u vagrant pm2 save

echo ""
echo "=== Provisionamento concluído com sucesso! ==="
echo "Laboratório 3 (API Gateway):        $GATEWAY_DIR"
echo "  Processos PM2: ms-usuarios (6001), ms-produtos (6002), ms-pedidos (6003), api-gateway (8080)"
echo "Laboratório 4 (Comunicação Síncrona): $SYNC_DIR"
echo "  Processo PM2: sync-servidor (5003)"
echo "Laboratório 5 (Comunicação Assíncrona): $ASYNC_DIR"
echo "  RabbitMQ (Docker): AMQP 5672, painel web 15672 (usuário/senha padrão: guest/guest)"
echo "  Executar: cd $ASYNC_DIR && npm run setup; depois npm run produtor e npm run consumidor (2 terminais)"
