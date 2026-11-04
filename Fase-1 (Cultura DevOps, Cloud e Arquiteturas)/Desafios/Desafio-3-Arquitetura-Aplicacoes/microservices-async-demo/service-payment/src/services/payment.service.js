// Regra de negócio do pagamento (simulada).
const db = require('../db/payments.db');

const LIMITE_APROVACAO = Number(process.env.LIMITE_APROVACAO || 1000);
const ATRASO_MS = Number(process.env.ATRASO_PROCESSAMENTO_MS || 2000);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function processPayment(evento) {
  // Idempotência: se este pedido já foi processado, devolve o mesmo resultado
  // em vez de cobrar de novo (o evento pode ser reentregue pelo broker).
  const existente = db.findByOrderId(evento.pedidoId);
  if (existente) {
    console.log(`[service-payment] pedido ${evento.pedidoId} já processado (${existente.status}); ignorando duplicata`);
    return existente;
  }

  await sleep(ATRASO_MS); // simula a ida a um gateway de pagamento

  const aprovado = evento.valor <= LIMITE_APROVACAO;
  return db.insertPayment({
    orderId: evento.pedidoId,
    valor: evento.valor,
    status: aprovado ? 'aprovado' : 'recusado',
    motivo: aprovado ? null : `valor acima do limite de ${LIMITE_APROVACAO}`,
  });
}

module.exports = { processPayment, LIMITE_APROVACAO };
