#!/usr/bin/env bash
# Teste de ponta a ponta do microservices-async-demo (Desafio 3 da Fase-1).
# Sobe RabbitMQ + ServiceOrder + ServicePayment, cria pedidos e confere o
# resultado do processamento assincrono. Usado pelo GitHub Actions e local.
#
# Uso: .github/scripts/teste-fluxo-microsservicos.sh <pasta-do-microservices-async-demo>
set -euo pipefail

DEMO_DIR="${1:?informe a pasta do microservices-async-demo}"
ORDER="http://localhost:3001"
PAYMENT="http://localhost:3002"

cd "$DEMO_DIR"

encerrar() {
  echo "--- logs (ultimas linhas) ---"
  docker compose logs --no-color --tail=20 service-order service-payment || true
  docker compose down -v --remove-orphans > /dev/null 2>&1 || true
}
trap encerrar EXIT

falha() { echo "FALHOU: $*"; exit 1; }

echo "=== Subindo o ambiente (docker compose up -d --build) ==="
docker compose up -d --build

echo "=== Aguardando os dois servicos ficarem saudaveis ==="
for _ in $(seq 1 60); do
  if curl -sf "$ORDER/health" > /dev/null && curl -sf "$PAYMENT/health" > /dev/null; then
    echo "ServiceOrder e ServicePayment no ar"
    break
  fi
  sleep 2
done
curl -sf "$ORDER/health" > /dev/null || falha "ServiceOrder nao respondeu em /health"
curl -sf "$PAYMENT/health" > /dev/null || falha "ServicePayment nao respondeu em /health"

criar_pedido() { # $1 = cliente, $2 = valor -> imprime o id
  local resp
  resp=$(curl -s -w '\n%{http_code}' -X POST "$ORDER/orders" \
    -H 'Content-Type: application/json' -d "{\"cliente\":\"$1\",\"valor\":$2}")
  [ "$(tail -n1 <<< "$resp")" = "201" ] || falha "POST /orders ($1) nao retornou 201: $resp"
  head -n1 <<< "$resp" | sed -E 's/.*"id":([0-9]+).*/\1/'
}

status_do_pedido() { curl -s "$ORDER/orders/$1" | sed -E 's/.*"status":"([a-z_]+)".*/\1/'; }

echo "=== 1) Pedidos respondem na hora com status pendente ==="
APROVADO=$(criar_pedido Maria 250)
RECUSADO=$(criar_pedido Joao 1500)
[ "$(status_do_pedido "$APROVADO")" = "pendente" ] || falha "pedido $APROVADO deveria nascer pendente"
echo "pedidos $APROVADO e $RECUSADO criados como pendente"

echo "=== 2) Processamento assincrono: pago e recusado ==="
for _ in $(seq 1 30); do
  if [ "$(status_do_pedido "$APROVADO")" = "pago" ] && [ "$(status_do_pedido "$RECUSADO")" = "recusado" ]; then
    break
  fi
  sleep 1
done
[ "$(status_do_pedido "$APROVADO")" = "pago" ] || falha "pedido $APROVADO deveria estar pago"
[ "$(status_do_pedido "$RECUSADO")" = "recusado" ] || falha "pedido $RECUSADO deveria estar recusado"
echo "pedido $APROVADO = pago, pedido $RECUSADO = recusado"

echo "=== 3) Validacao e recurso inexistente ==="
[ "$(curl -s -o /dev/null -w '%{http_code}' -X POST "$ORDER/orders" -H 'Content-Type: application/json' -d '{"cliente":"","valor":-1}')" = "400" ] || falha "dados invalidos deveriam retornar 400"
[ "$(curl -s -o /dev/null -w '%{http_code}' "$ORDER/orders/9999")" = "404" ] || falha "pedido inexistente deveria retornar 404"
[ "$(curl -s -o /dev/null -w '%{http_code}' "$PAYMENT/payments/$APROVADO")" = "200" ] || falha "pagamento do pedido $APROVADO deveria existir"
echo "400, 404 e consulta de pagamento OK"

echo ""
echo "=== TODOS OS TESTES PASSARAM ==="
