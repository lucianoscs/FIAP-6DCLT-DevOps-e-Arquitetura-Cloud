// Consome pedido.criado, processa o pagamento e publica o resultado.
const { getChannel, QUEUE_PEDIDO_CRIADO } = require('./broker');
const { processPayment } = require('../services/payment.service');
const { publishPaymentResult } = require('./publisher');

function lerEvento(msg) {
  const evento = JSON.parse(msg.content.toString());
  if (!Number.isInteger(evento.pedidoId) || typeof evento.valor !== 'number') {
    throw new Error('evento pedido.criado sem pedidoId ou valor');
  }
  return evento;
}

async function startConsumer() {
  const channel = getChannel();
  await channel.prefetch(1); // um pagamento por vez: o próximo só chega depois do ack
  await channel.consume(QUEUE_PEDIDO_CRIADO, async (msg) => {
    if (!msg) return;
    try {
      const evento = lerEvento(msg);
      console.log(`[service-payment] pedido ${evento.pedidoId} recebido (valor ${evento.valor})`);
      const payment = await processPayment(evento);
      await publishPaymentResult(payment);
      channel.ack(msg); // só confirma depois de gravar e publicar o resultado
    } catch (err) {
      // Mensagem inválida ou falha no processamento: vai para a DLQ pedido.criado.dlq
      console.error(`[service-payment] mensagem enviada para a DLQ: ${err.message}`);
      channel.nack(msg, false, false);
    }
  });
  console.log(`[service-payment] consumindo ${QUEUE_PEDIDO_CRIADO}`);
}

module.exports = { startConsumer };
