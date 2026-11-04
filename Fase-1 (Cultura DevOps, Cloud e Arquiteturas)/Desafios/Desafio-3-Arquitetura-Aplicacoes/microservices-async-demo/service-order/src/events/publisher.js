// Publica o evento pedido.criado (comunicação assíncrona: o ServiceOrder não espera o pagamento).
const { getChannel, QUEUE_PEDIDO_CRIADO } = require('./broker');

async function publishOrderCreated(order) {
  const channel = getChannel();
  const evento = {
    tipo: 'pedido.criado',
    pedidoId: order.id,
    cliente: order.cliente,
    valor: order.valor,
    criadoEm: order.criado_em,
  };
  channel.sendToQueue(QUEUE_PEDIDO_CRIADO, Buffer.from(JSON.stringify(evento)), {
    persistent: true, // a mensagem sobrevive a um reinício do broker
    contentType: 'application/json',
    messageId: `pedido-${order.id}`,
  });
  await channel.waitForConfirms(); // garante que o broker recebeu a mensagem
  console.log(`[service-order] pedido ${order.id} publicado em ${QUEUE_PEDIDO_CRIADO}`);
}

module.exports = { publishOrderCreated };
