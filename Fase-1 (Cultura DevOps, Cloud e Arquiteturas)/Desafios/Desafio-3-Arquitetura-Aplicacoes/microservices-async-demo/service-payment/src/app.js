// ServicePayment: processa pagamentos a partir do evento pedido.criado.
// Não há endpoint para criar pagamento: a entrada é a fila; a API REST é só de consulta.
const express = require('express');
const db = require('./db/payments.db');
const broker = require('./events/broker');
const { startConsumer } = require('./events/consumer');

const PORT = Number(process.env.PORT || 3002);
const RABBITMQ_URL = process.env.RABBITMQ_URL || 'amqp://demo:demo@localhost:5672';

const app = express();

app.get('/health', (req, res) => {
  const ok = broker.isConnected();
  res.status(ok ? 200 : 503).json({ servico: 'service-payment', status: ok ? 'ok' : 'sem-mensageria' });
});

app.get('/payments', (req, res) => res.status(200).json(db.findAll()));

app.get('/payments/:orderId', (req, res) => {
  const orderId = Number(req.params.orderId);
  if (!Number.isInteger(orderId) || orderId <= 0) return res.status(400).json({ erro: 'orderId inválido' });
  const payment = db.findByOrderId(orderId);
  if (!payment) return res.status(404).json({ erro: 'pagamento não encontrado (ainda em processamento?)' });
  return res.status(200).json(payment);
});

async function start() {
  db.init();
  await broker.connect(RABBITMQ_URL);
  await startConsumer();
  app.listen(PORT, () => console.log(`[service-payment] ouvindo na porta ${PORT}`));
}

start().catch((err) => {
  console.error('[service-payment] falha ao iniciar:', err.message);
  process.exit(1);
});
