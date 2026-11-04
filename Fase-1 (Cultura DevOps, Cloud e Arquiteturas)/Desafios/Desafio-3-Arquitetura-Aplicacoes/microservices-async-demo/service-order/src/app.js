// ServiceOrder: cria e lista pedidos (POST /orders, GET /orders, GET /orders/:id).
const express = require('express');
const db = require('./db/orders.db');
const broker = require('./events/broker');
const { startConsumer } = require('./events/consumer');
const routes = require('./routes/orders.routes');

const PORT = Number(process.env.PORT || 3001);
const RABBITMQ_URL = process.env.RABBITMQ_URL || 'amqp://demo:demo@localhost:5672';

const app = express();
app.use(express.json());

app.get('/health', (req, res) => {
  const ok = broker.isConnected();
  res.status(ok ? 200 : 503).json({ servico: 'service-order', status: ok ? 'ok' : 'sem-mensageria' });
});
app.use(routes);

// JSON malformado no corpo: 400 em vez de 500
app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed') return res.status(400).json({ erro: 'JSON inválido' });
  console.error('[service-order] erro inesperado:', err);
  return res.status(500).json({ erro: 'erro interno' });
});

async function start() {
  db.init();
  await broker.connect(RABBITMQ_URL);
  await startConsumer();
  app.listen(PORT, () => console.log(`[service-order] ouvindo na porta ${PORT}`));
}

start().catch((err) => {
  console.error('[service-order] falha ao iniciar:', err.message);
  process.exit(1);
});
