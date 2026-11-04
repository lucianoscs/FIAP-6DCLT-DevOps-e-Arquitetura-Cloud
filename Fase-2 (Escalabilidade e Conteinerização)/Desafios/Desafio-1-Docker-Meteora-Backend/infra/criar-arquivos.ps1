# =============================================================
# criar-arquivos.ps1
# Cria .dockerignore, .env e o secret do ambiente PROD.
# Execute na RAIZ do projeto (PowerShell):
#   powershell -ExecutionPolicy Bypass -File .\criar-arquivos.ps1
# =============================================================
$ErrorActionPreference = "Stop"

$dockerignore = @'
node_modules
dist
coverage
.git
.gitignore
.env
.env.*
secrets
.vscode
npm-debug.log
Dockerfile
docker-compose.yml
docker-compose.prod.yml
.dockerignore
README.md
criar-arquivos.ps1
'@

$envLab = @'
POSTGRES_USER=meteora_user
POSTGRES_PASSWORD=meteora_password
POSTGRES_DB=meteora_db
POSTGRES_HOST_PORT=5432

# Usadas so se voce rodar o Prisma direto no Windows (fora do container)
DATABASE_URL="postgresql://meteora_user:meteora_password@localhost:5432/meteora_db?schema=public"
DIRECT_URL="postgresql://meteora_user:meteora_password@localhost:5432/meteora_db?schema=public"
PORT=3000
'@

Set-Content -Path .dockerignore -Value $dockerignore -Encoding ascii
Set-Content -Path .env -Value $envLab -Encoding ascii

# Secret do ambiente PROD (use uma senha propria; nao precisa ser a do lab)
New-Item -ItemType Directory -Force secrets | Out-Null
if (-not (Test-Path "secrets\db_password.txt")) {
    Set-Content -Path "secrets\db_password.txt" -Value "meteora_prod_password" -NoNewline -Encoding ascii
}

# Garante que o secret nunca va para o Git
$gi = ""
if (Test-Path .gitignore) { $gi = Get-Content .gitignore -Raw }
if ($gi -notmatch "(?m)^secrets/") { Add-Content -Path .gitignore -Value "`nsecrets/" }

Write-Host "OK: .dockerignore, .env e secrets\db_password.txt criados." -ForegroundColor Green
