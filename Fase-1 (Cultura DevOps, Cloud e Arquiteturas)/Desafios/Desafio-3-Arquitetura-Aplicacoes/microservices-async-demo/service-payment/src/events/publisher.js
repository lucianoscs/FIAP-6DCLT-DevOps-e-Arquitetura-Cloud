// Publica o resultado do pagamento no exchange "pagamentos"
// com a routing key pagamento.aprovado ou pagamento.recusado.
const { getChannel, EXCHANGE_PAGAMENTOS } = require('./broker');

async function publishPaymentResult(payment) {
  const channel = getChannel();
  const routingKey = payment.status === 'aprovado' ? 'pagamento.aprovado' : 'pagamento.recusado';
  const evento = {
    tipo: routingKey,
    pedidoId: payment.order_id,
    pagamentoId: payment.id,
    valor: payment.valor,
    motivo: payment.motivo,
    processadoEm: payment.processado_em,
  };
  channel.publish(EXCHANGE_PAGAMENTOS, routingKey, Buffer.from(JSON.stringify(evento)), {
    persistent: true,
    contentType: 'application/json',
    messageId: `pagamento-${payment.id}`,
  });
  await channel.waitForConfirms();
  console.log(`[service-payment] pedido ${payment.order_id}: ${routingKey} publicado`);
}

module.exports = { publishPaymentResult };
