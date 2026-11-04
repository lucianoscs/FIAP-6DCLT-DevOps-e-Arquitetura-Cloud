#!/usr/bin/env bash

# Interrompe em caso de erro
set -e

# Evita prompts interativos durante a instalação do apt
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a

echo "=== [1/6] Atualizando pacotes do sistema ==="
sudo apt-get update -y
sudo apt-get upgrade -y

echo "=== [2/6] Instalando dependências básicas e Git ==="
sudo apt-get install -y \
    curl \
    git \
    build-essential \
    unzip \
    ca-certificates \
    gnupg \
    lsb-release

echo "=== [3/6] Instalando Docker Engine e Docker Compose plugin ==="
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

# Permite ao usuário vagrant rodar "docker"/"docker compose" sem sudo
# (efetivo a partir da próxima sessão SSH, ex.: um novo "vagrant ssh")
sudo usermod -aG docker vagrant

# Shim de compatibilidade: o pacote moderno instala apenas o plugin
# "docker compose" (sem hífen), mas o script start-docker.sh deste
# laboratório chama o binário clássico "docker-compose" (com hífen).
# Sem isso, "./start-docker.sh start" falha com "comando não encontrado".
if ! command -v docker-compose &> /dev/null; then
    echo "Criando shim de compatibilidade: docker-compose -> docker compose..."
    sudo tee /usr/local/bin/docker-compose > /dev/null <<'EOF'
#!/usr/bin/env bash
exec docker compose "$@"
EOF
    sudo chmod +x /usr/local/bin/docker-compose
fi

echo "=== [4/6] Instalando Node.js v20 LTS (opcional - útil para depuração ou execução manual/local) ==="
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    sudo apt-get install -y nodejs
    sudo npm install -g npm@10
else
    echo "Node.js já instalado."
fi

echo "=== [5/6] Clonando repositório oficial (Aula 1 - Sistema de Investimentos / Microservices) ==="
TMP_CLONE_DIR="/tmp/dclt-repo"
APP_DIR="/var/www/sistema-investimentos-microservices"

if [ -d "$APP_DIR" ]; then
    echo "Limpando diretório antigo $APP_DIR..."
    sudo rm -rf "$APP_DIR"
fi

sudo mkdir -p /var/www
sudo rm -rf "$TMP_CLONE_DIR"

echo "Clonando repositório FIAP-DCLT-arquiteturas..."
sudo git clone --depth 1 https://github.com/FIAP/FIAP-DCLT-arquiteturas.git "$TMP_CLONE_DIR"

if [ -d "$TMP_CLONE_DIR/aula1/sistema-investimentos/microservices" ]; then
    SRC_DIR="$TMP_CLONE_DIR/aula1/sistema-investimentos/microservices"
    echo "Diretório aula1/sistema-investimentos/microservices localizado com sucesso!"
else
    echo "ERRO: Pasta aula1/sistema-investimentos/microservices não encontrada no repositório."
    exit 1
fi

sudo cp -r "$SRC_DIR" "$APP_DIR"
sudo rm -rf "$TMP_CLONE_DIR"
sudo chown -R vagrant:vagrant "$APP_DIR"

# Remove o atributo "version" do docker-compose.yml (obsoleto no Compose v2,
# gera apenas um aviso no log, mas não afeta o funcionamento)
if [ -f "$APP_DIR/docker-compose.yml" ]; then
    sudo sed -i '/^version:\s*["'"'"']\?[0-9.]\+["'"'"']\?\s*$/d' "$APP_DIR/docker-compose.yml"
fi

# ---------------------------------------------------------------------------
# Correções aplicadas sobre o repositório oficial (o repositório é re-clonado a
# cada provisionamento, então os ajustes precisam viver aqui para não se perderem)
#   (a) Swagger do Gateway: app.js procura ./src/routes/*.js, pasta que não existe
#       no repositório -> spec vazia ("No operations defined in spec!").
#   (b) Proxy do Gateway: express.json() consome o corpo da requisição antes do
#       proxy; sem fixRequestBody os POST via Gateway (porta 3000) dão timeout/408.
#   (c) Docker Compose sem política de restart: após "vagrant reload" os
#       containers não voltariam sozinhos.
# ---------------------------------------------------------------------------
echo "Aplicando correções no API Gateway e no Docker Compose..."
GW_APP="$APP_DIR/api-gateway/src/app.js"
GW_ROUTES="$APP_DIR/api-gateway/src/routes"

# (a) Documentação OpenAPI de todas as rotas expostas pelo Gateway
sudo mkdir -p "$GW_ROUTES"
sudo tee "$GW_ROUTES/swagger-docs.js" > /dev/null <<'SWAGGER_DOCS_EOF'
/**
 * Documentação OpenAPI (Swagger) do API Gateway.
 *
 * Este arquivo NÃO contém lógica: o swagger-jsdoc lê apenas os blocos de
 * comentário marcados com a tag de OpenAPI (app.js aponta para ./src/routes/*.js) e monta a spec
 * servida em http://localhost:3000/api-docs.
 * Rotas documentadas conforme o código real de cada microsserviço.
 */

/**
 * @openapi
 * components:
 *   securitySchemes:
 *     bearerAuth:
 *       type: http
 *       scheme: bearer
 *       description: Token retornado por /api/auth/login (formato mock-jwt-token-<id>-<timestamp>)
 *   schemas:
 *     Erro:
 *       type: object
 *       properties:
 *         error:
 *           type: string
 *     Usuario:
 *       type: object
 *       properties:
 *         id: { type: integer, example: 2 }
 *         name: { type: string, example: Luciano Silva }
 *         email: { type: string, example: luciano@teste.com }
 *         cpf: { type: string, example: "12345678909" }
 *         risk_profile: { type: string, enum: [conservador, moderado, arrojado] }
 *         balance: { type: number, example: 0 }
 *         is_active: { type: boolean }
 */

/**
 * @openapi
 * /health:
 *   get:
 *     summary: Health check do Gateway
 *     tags: [Gateway]
 *     responses:
 *       200:
 *         description: Gateway saudável, com a URL interna de cada microsserviço
 * /services/status:
 *   get:
 *     summary: Status agregado de todos os microsserviços
 *     tags: [Gateway]
 *     responses:
 *       200:
 *         description: Resultado do /health de cada serviço (healthy/unhealthy)
 */

/**
 * @openapi
 * /api/auth/register:
 *   post:
 *     summary: Registrar novo usuário (Identity Service)
 *     tags: [Identity]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [name, email, password, cpf]
 *             properties:
 *               name: { type: string, minLength: 3, maxLength: 100, example: Luciano Silva }
 *               email: { type: string, format: email, example: luciano@teste.com }
 *               password: { type: string, minLength: 6, example: "123456" }
 *               cpf: { type: string, description: Exatamente 11 dígitos numéricos, example: "12345678909" }
 *               phone: { type: string }
 *               risk_profile: { type: string, enum: [conservador, moderado, arrojado] }
 *     responses:
 *       201:
 *         description: Usuário criado
 *       400:
 *         description: Dados inválidos
 *       409:
 *         description: E-mail ou CPF já cadastrado
 * /api/auth/login:
 *   post:
 *     summary: Login (retorna token mock)
 *     tags: [Identity]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [email, password]
 *             properties:
 *               email: { type: string, example: luciano@teste.com }
 *               password: { type: string, example: "123456" }
 *     responses:
 *       200:
 *         description: Login realizado, com token e dados do usuário
 *       401:
 *         description: Credenciais inválidas
 * /api/auth/logout:
 *   post:
 *     summary: Logout
 *     tags: [Identity]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Logout realizado
 *       401:
 *         description: Token ausente ou inválido
 * /api/auth/refresh:
 *   post:
 *     summary: Renovar token de acesso
 *     tags: [Identity]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [refresh_token]
 *             properties:
 *               refresh_token: { type: string }
 *     responses:
 *       200:
 *         description: Novo token
 *       400:
 *         description: Refresh token obrigatório
 * /api/auth/change-password:
 *   put:
 *     summary: Alterar senha
 *     tags: [Identity]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [current_password, new_password]
 *             properties:
 *               current_password: { type: string }
 *               new_password: { type: string, minLength: 6 }
 *     responses:
 *       200:
 *         description: Senha alterada
 *       401:
 *         description: Token ausente ou inválido
 * /api/auth/validate:
 *   get:
 *     summary: Validar token
 *     tags: [Identity]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Token válido, com dados do usuário
 *       401:
 *         description: Token ausente ou inválido
 * /api/users/profile:
 *   get:
 *     summary: Obter perfil do usuário autenticado
 *     tags: [Identity]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Perfil do usuário
 *       401:
 *         description: Token ausente ou inválido
 *       404:
 *         description: Usuário não encontrado
 *   put:
 *     summary: Atualizar perfil do usuário autenticado
 *     tags: [Identity]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               name: { type: string }
 *               phone: { type: string }
 *               risk_profile: { type: string, enum: [conservador, moderado, arrojado] }
 *     responses:
 *       200:
 *         description: Perfil atualizado
 *       401:
 *         description: Token ausente ou inválido
 */

/**
 * @openapi
 * /api/assets:
 *   get:
 *     summary: Listar ativos (Asset Service)
 *     tags: [Assets]
 *     parameters:
 *       - { in: query, name: type, schema: { type: string }, example: acao }
 *       - { in: query, name: sector, schema: { type: string } }
 *       - { in: query, name: limit, schema: { type: integer, default: 50 } }
 *     responses:
 *       200:
 *         description: Lista de ativos (ex. PETR4, VALE3)
 * /api/assets/{id}:
 *   get:
 *     summary: Detalhes de um ativo
 *     tags: [Assets]
 *     parameters:
 *       - { in: path, name: id, required: true, schema: { type: integer }, example: 1 }
 *     responses:
 *       200:
 *         description: Ativo encontrado
 *       404:
 *         description: Ativo não encontrado
 * /api/assets/market/top-gainers:
 *   get:
 *     summary: Maiores altas do mercado
 *     tags: [Assets]
 *     responses:
 *       200:
 *         description: Ranking de maiores altas
 * /api/market-data/{symbol}:
 *   get:
 *     summary: Dados de mercado de um símbolo
 *     tags: [Assets]
 *     parameters:
 *       - { in: path, name: symbol, required: true, schema: { type: string }, example: PETR4 }
 *     responses:
 *       200:
 *         description: Dados de mercado
 *       404:
 *         description: Símbolo não encontrado
 * /api/market-data/batch:
 *   post:
 *     summary: Dados de mercado de vários símbolos
 *     tags: [Assets]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [symbols]
 *             properties:
 *               symbols:
 *                 type: array
 *                 items: { type: string }
 *                 example: [PETR4, VALE3]
 *     responses:
 *       200:
 *         description: Dados de mercado por símbolo
 *       400:
 *         description: Lista de símbolos obrigatória
 */

/**
 * @openapi
 * /api/portfolios:
 *   get:
 *     summary: Carteira do usuário (Portfolio Service)
 *     tags: [Portfolio]
 *     responses:
 *       200:
 *         description: Carteira
 * /api/portfolios/diversification:
 *   get:
 *     summary: Análise de diversificação
 *     tags: [Portfolio]
 *     responses:
 *       200:
 *         description: Diversificação por tipo e setor
 * /api/positions:
 *   get:
 *     summary: Posições detalhadas
 *     tags: [Portfolio]
 *     responses:
 *       200:
 *         description: Lista de posições
 * /api/positions/{id}:
 *   get:
 *     summary: Detalhes de uma posição
 *     tags: [Portfolio]
 *     parameters:
 *       - { in: path, name: id, required: true, schema: { type: integer }, example: 1 }
 *     responses:
 *       200:
 *         description: Posição encontrada
 *       404:
 *         description: Posição não encontrada
 */

/**
 * @openapi
 * /api/transactions:
 *   get:
 *     summary: Histórico de transações (Transaction Service)
 *     tags: [Transactions]
 *     parameters:
 *       - { in: query, name: type, schema: { type: string } }
 *       - { in: query, name: status, schema: { type: string } }
 *       - { in: query, name: limit, schema: { type: integer, default: 50 } }
 *     responses:
 *       200:
 *         description: Lista de transações
 * /api/transactions/statistics:
 *   get:
 *     summary: Estatísticas de transações
 *     tags: [Transactions]
 *     responses:
 *       200:
 *         description: Estatísticas
 * /api/orders/buy:
 *   post:
 *     summary: Ordem de compra
 *     tags: [Transactions]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [asset_id, quantity, price]
 *             properties:
 *               asset_id: { type: integer, example: 1 }
 *               symbol: { type: string, example: PETR4 }
 *               quantity: { type: number, example: 10 }
 *               price: { type: number, example: 32.5 }
 *     responses:
 *       201:
 *         description: Ordem executada
 *       400:
 *         description: Campos obrigatórios ausentes
 * /api/orders/sell:
 *   post:
 *     summary: Ordem de venda
 *     tags: [Transactions]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [asset_id, quantity, price]
 *             properties:
 *               asset_id: { type: integer, example: 1 }
 *               symbol: { type: string, example: PETR4 }
 *               quantity: { type: number, example: 5 }
 *               price: { type: number, example: 33.0 }
 *     responses:
 *       201:
 *         description: Ordem executada
 *       400:
 *         description: Campos obrigatórios ausentes
 */

/**
 * @openapi
 * /api/balance:
 *   get:
 *     summary: Saldo do usuário (Financial Service)
 *     tags: [Financial]
 *     responses:
 *       200:
 *         description: Saldo
 * /api/balance/deposit:
 *   post:
 *     summary: Depósito
 *     tags: [Financial]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [amount]
 *             properties:
 *               amount: { type: number, minimum: 0.01, example: 1000 }
 *     responses:
 *       200:
 *         description: Depósito realizado
 *       400:
 *         description: Valor inválido
 * /api/pnl:
 *   get:
 *     summary: Lucro e prejuízo (P&L)
 *     tags: [Financial]
 *     responses:
 *       200:
 *         description: P&L
 * /api/pnl/report:
 *   get:
 *     summary: Relatório de P&L
 *     tags: [Financial]
 *     responses:
 *       200:
 *         description: Relatório
 * /api/dividends:
 *   get:
 *     summary: Histórico de dividendos
 *     tags: [Financial]
 *     parameters:
 *       - { in: query, name: year, schema: { type: integer } }
 *       - { in: query, name: status, schema: { type: string } }
 *       - { in: query, name: limit, schema: { type: integer, default: 50 } }
 *     responses:
 *       200:
 *         description: Lista de dividendos
 * /api/dividends/summary:
 *   get:
 *     summary: Resumo de dividendos
 *     tags: [Financial]
 *     responses:
 *       200:
 *         description: Resumo
 */
SWAGGER_DOCS_EOF

# (b) Reenvio do corpo (body) das requisições pelo proxy do Gateway
sudo sed -i "s|const { createProxyMiddleware } = require('http-proxy-middleware');|const { createProxyMiddleware, fixRequestBody } = require('http-proxy-middleware');|" "$GW_APP"
sudo sed -i "s|app.use(path, createProxyMiddleware(serviceProxies\[path\]));|app.use(path, createProxyMiddleware({ ...serviceProxies[path], onProxyReq: fixRequestBody }));|" "$GW_APP"
if ! grep -q "createProxyMiddleware, fixRequestBody" "$GW_APP" || ! grep -q "onProxyReq: fixRequestBody" "$GW_APP"; then
    echo "ERRO: patch do proxy não foi aplicado (o app.js do repositório mudou?)."
    exit 1
fi

# (c) Política de restart (o Compose mescla automaticamente docker-compose.override.yml)
sudo tee "$APP_DIR/docker-compose.override.yml" > /dev/null <<'OVERRIDE_EOF'
services:
  api-gateway:
    restart: unless-stopped
  identity-service:
    restart: unless-stopped
  asset-service:
    restart: unless-stopped
  portfolio-service:
    restart: unless-stopped
  transaction-service:
    restart: unless-stopped
  financial-service:
    restart: unless-stopped
OVERRIDE_EOF

sudo chown -R vagrant:vagrant "$APP_DIR"

echo "=== [6/6] Subindo os microsserviços via Docker Compose ==="
cd "$APP_DIR"
sudo chmod +x start-docker.sh start-all-services.sh 2>/dev/null || true

# Usa o script oficial do próprio repositório, que encapsula "docker compose"
# (build das imagens + subida dos 6 containers: gateway + 5 microsserviços)
sudo ./start-docker.sh build
sudo ./start-docker.sh start

echo "Aguardando o API Gateway responder em /health..."
GATEWAY_OK="nao"
for i in $(seq 1 30); do
    if curl -sf http://localhost:3000/health > /dev/null; then
        echo "API Gateway respondendo!"
        GATEWAY_OK="sim"
        break
    fi
    sleep 2
done

if [ "$GATEWAY_OK" = "nao" ]; then
    echo "Aviso: o API Gateway ainda não respondeu após 60s."
    echo "Verifique dentro da VM com: cd $APP_DIR && ./start-docker.sh status && ./start-docker.sh logs"
fi

if [ "$GATEWAY_OK" = "sim" ]; then
    if curl -sf http://localhost:3000/api-docs/swagger-ui-init.js | grep -q '"/api/assets"'; then
        echo "Swagger OK: spec do Gateway contém as rotas (/api-docs)."
    else
        echo "Aviso: a spec do Swagger ainda está vazia. Verifique: ./start-docker.sh logs api-gateway"
    fi
fi

echo ""
echo "=== Provisionamento do Sistema de Investimentos (Microservices) concluído com sucesso! ==="
echo "Local do projeto: $APP_DIR"
echo "Serviços: api-gateway (3000), identity-service (3001), asset-service (3002), portfolio-service (3003), transaction-service (3004), financial-service (3005)"
echo "Gerencie com: cd $APP_DIR && ./start-docker.sh [start|stop|status|logs|build|shell <serviço>|cleanup]"
