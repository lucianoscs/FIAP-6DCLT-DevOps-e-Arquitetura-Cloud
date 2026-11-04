// Consome os eventos de retorno (pagamento.aprovado / pagamento.recusado) e atualiza o pedido.
const { getChannel, QUEUE_RETORNO_PAGAMENTO } = require('./broker');
const db = require('../db/orders.db');

const STATUS_POR_EVENTO = {
  'pagamento.aprovado': 'pago',
  'pagamento.recusado': 'recusado',
};

async function startConsumer() {
  const channel = getChannel();
  await channel.prefetch(10);
  await channel.consume(QUEUE_RETORNO_PAGAMENTO, (msg) => {
    if (!msg) return;
    try {
      const evento = JSON.parse(msg.content.toString());
      const status = STATUS_POR_EVENTO[msg.fields.routingKey];
      if (!status || !Number.isInteger(evento.pedidoId)) throw new Error('evento inválido');
      // Idempotente: reprocessar o mesmo evento só regrava o mesmo status
      const atualizado = db.updateStatus(evento.pedidoId, status);
      console.log(`[service-order] pedido ${evento.pedidoId} -> ${status}${atualizado ? '' : ' (pedido não encontrado)'}`);
      channel.ack(msg);
    } catch (err) {
      console.error(`[service-order] evento de pagamento descartado: ${err.message}`);
      channel.nack(msg, false, false);
    }
  });
  console.log(`[service-order] consumindo ${QUEUE_RETORNO_PAGAMENTO}`);
}

module.exports = { startConsumer };
