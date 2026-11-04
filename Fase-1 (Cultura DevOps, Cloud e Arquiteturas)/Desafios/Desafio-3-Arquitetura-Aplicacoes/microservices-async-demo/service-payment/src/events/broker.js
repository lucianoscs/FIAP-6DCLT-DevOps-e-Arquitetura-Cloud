// Conexão com o RabbitMQ e declaração da topologia usada pelo ServicePayment.
const amqp = require('amqplib');

const QUEUE_PEDIDO_CRIADO = 'pedido.criado';
const QUEUE_PEDIDO_CRIADO_DLQ = 'pedido.criado.dlq';
const EXCHANGE_PAGAMENTOS = 'pagamentos';

// Mesmos argumentos declarados pelo ServiceOrder (devem ser idênticos).
// Mensagens rejeitadas (nack sem requeue) vão para a dead-letter queue pedido.criado.dlq.
const PEDIDO_CRIADO_ARGS = {
  durable: true,
  arguments: {
    'x-dead-letter-exchange': '',
    'x-dead-letter-routing-key': QUEUE_PEDIDO_CRIADO_DLQ,
  },
};

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let connection = null;
let channel = null;

async function connect(url, { tentativas = 30, intervaloMs = 2000 } = {}) {
  for (let i = 1; i <= tentativas; i++) {
    try {
      connection = await amqp.connect(url);
      channel = await connection.createConfirmChannel();
      await channel.assertQueue(QUEUE_PEDIDO_CRIADO_DLQ, { durable: true });
      await channel.assertQueue(QUEUE_PEDIDO_CRIADO, PEDIDO_CRIADO_ARGS);
      await channel.assertExchange(EXCHANGE_PAGAMENTOS, 'topic', { durable: true });
      connection.on('close', () => {
        console.error('[service-payment] conexão com o RabbitMQ encerrada; reiniciando o serviço');
        process.exit(1);
      });
      console.log('[service-payment] conectado ao RabbitMQ');
      return channel;
    } catch (err) {
      console.log(`[service-payment] RabbitMQ indisponível (tentativa ${i}/${tentativas}): ${err.message}`);
      await sleep(intervaloMs);
    }
  }
  throw new Error('não foi possível conectar ao RabbitMQ');
}

const getChannel = () => channel;
const isConnected = () => channel !== null;

module.exports = { connect, getChannel, isConnected, QUEUE_PEDIDO_CRIADO, EXCHANGE_PAGAMENTOS };
