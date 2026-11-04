// Conexão com o RabbitMQ e declaração da topologia usada pelo ServiceOrder.
// A topologia é idempotente (assert*): declarar de novo algo que já existe não muda nada.
const amqp = require('amqplib');

const QUEUE_PEDIDO_CRIADO = 'pedido.criado';
const QUEUE_PEDIDO_CRIADO_DLQ = 'pedido.criado.dlq';
const EXCHANGE_PAGAMENTOS = 'pagamentos';
const QUEUE_RETORNO_PAGAMENTO = 'service-order.pagamentos';

// Argumentos da fila pedido.criado: precisam ser idênticos nos dois serviços,
// senão o RabbitMQ recusa a declaração (PRECONDITION_FAILED).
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
      // Canal com confirmação: o publish só é dado como feito quando o broker confirma.
      channel = await connection.createConfirmChannel();
      await declararTopologia(channel);
      connection.on('close', () => {
        console.error('[service-order] conexão com o RabbitMQ encerrada; reiniciando o serviço');
        process.exit(1); // o Docker Compose (restart: unless-stopped) sobe o serviço de novo
      });
      console.log('[service-order] conectado ao RabbitMQ');
      return channel;
    } catch (err) {
      console.log(`[service-order] RabbitMQ indisponível (tentativa ${i}/${tentativas}): ${err.message}`);
      await sleep(intervaloMs);
    }
  }
  throw new Error('não foi possível conectar ao RabbitMQ');
}

async function declararTopologia(ch) {
  await ch.assertQueue(QUEUE_PEDIDO_CRIADO_DLQ, { durable: true });
  await ch.assertQueue(QUEUE_PEDIDO_CRIADO, PEDIDO_CRIADO_ARGS);
  await ch.assertExchange(EXCHANGE_PAGAMENTOS, 'topic', { durable: true });
  await ch.assertQueue(QUEUE_RETORNO_PAGAMENTO, { durable: true });
  // Recebe pagamento.aprovado e pagamento.recusado
  await ch.bindQueue(QUEUE_RETORNO_PAGAMENTO, EXCHANGE_PAGAMENTOS, 'pagamento.*');
}

const getChannel = () => channel;
const isConnected = () => channel !== null;

module.exports = {
  connect,
  getChannel,
  isConnected,
  QUEUE_PEDIDO_CRIADO,
  QUEUE_RETORNO_PAGAMENTO,
};
