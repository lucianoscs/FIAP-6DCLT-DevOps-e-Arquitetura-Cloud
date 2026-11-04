#!/usr/bin/env bash
# CloudAWSPizza - comandos executados na EC2 (Amazon Linux 2023), Passos 7, 8, 10 e 11 do guia.
# Rode bloco a bloco no terminal da EC2 (EC2 Instance Connect ou SSH com labsuser.pem).
# Sem chaves de acesso: as credenciais vem do perfil da instancia (LabInstanceProfile -> LabRole).
#
# Substitua antes de usar:
#   BUCKET      -> cloudawspizza-arquivos-<ID-DA-CONTA>
#   RDS_ENDPOINT-> endpoint copiado em RDS > Databases > cloudawspizza-db
set -euo pipefail

BUCKET="cloudawspizza-arquivos-<ID-DA-CONTA>"
RDS_ENDPOINT="<ENDPOINT-DO-RDS>"
REGION="us-east-1"

# --- Passo 7: servidor web e cliente MySQL ---------------------------------
sudo dnf update -y
sudo dnf install -y nginx mariadb105
sudo systemctl enable --now nginx

# --- Passo 7: S3 pelo perfil da instancia e publicacao da pagina -----------
aws s3 ls "s3://${BUCKET}/"
aws s3 cp "s3://${BUCKET}/estaticos/index.html" /tmp/index.html
sudo cp /tmp/index.html /usr/share/nginx/html/index.html
echo "teste" > /tmp/comp.txt
aws s3 cp /tmp/comp.txt "s3://${BUCKET}/comprovantes/comp-teste.txt"
# Navegador: http://<IP-PUBLICO>  (http, nao https)

# --- Passo 7: RDS (a senha e pedida no prompt) -----------------------------
# mysql -h "${RDS_ENDPOINT}" -u adminpizza -p pizzaria < pedidos.sql

# --- Passo 8: invocar a Lambda (simula o registro de um novo pedido) -------
aws lambda invoke --function-name NotificaNovoPedido --region "${REGION}" \
  --cli-binary-format raw-in-base64-out \
  --payload '{"pedido_id":1,"cliente":"Maria","sabor":"Margherita","valor":49.9}' \
  resposta.json
cat resposta.json

# --- Passo 9.4 (opcional): teste curto do alarme de CPU --------------------
# for i in 1 2; do yes > /dev/null & done   # carga em 2 vCPUs por 10-15 min
# pkill yes                                 # ENCERRE a carga (t3 Unlimited cobra excedente)

# --- Passo 10 (opcional): CloudWatch Agent (disco e memoria) ---------------
# sudo dnf install -y amazon-cloudwatch-agent
# sudo cp amazon-cloudwatch-agent.json /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
# sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config \
#   -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

# --- Passo 11: comprovar a identidade sem chaves no servidor ---------------
aws sts get-caller-identity          # Arn com assumed-role/LabRole
ls ~/.aws 2>/dev/null || echo "sem arquivo de credenciais"
aws s3 ls "s3://${BUCKET}/"
