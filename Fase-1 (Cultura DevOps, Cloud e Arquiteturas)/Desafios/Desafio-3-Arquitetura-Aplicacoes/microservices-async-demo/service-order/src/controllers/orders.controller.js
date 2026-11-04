const db = require('../db/orders.db');
const { publishOrderCreated } = require('../events/publisher');

function validar(body) {
  const erros = [];
  if (typeof body?.cliente !== 'string' || body.cliente.trim().length < 2) {
    erros.push('"cliente" é obrigatório (texto com ao menos 2 caracteres)');
  }
  if (typeof body?.valor !== 'number' || !Number.isFinite(body.valor) || body.valor <= 0) {
    erros.push('"valor" é obrigatório (número maior que zero)');
  }
  return erros;
}

// POST /orders: grava o pedido como "pendente", publica pedido.criado e responde na hora.
async function createOrder(req, res) {
  const erros = validar(req.body);
  if (erros.length) return res.status(400).json({ erros });

  const order = db.insertOrder({ cliente: req.body.cliente.trim(), valor: req.body.valor });
  try {
    await publishOrderCreated(order);
  } catch (err) {
    // Sem o evento o pagamento nunca aconteceria: desfaz o pedido e avisa o cliente.
    db.deleteById(order.id);
    console.error(`[service-order] falha ao publicar o pedido ${order.id}: ${err.message}`);
    return res.status(503).json({ erro: 'mensageria indisponível, tente novamente' });
  }
  return res.status(201).location(`/orders/${order.id}`).json(order);
}

function listOrders(req, res) {
  return res.status(200).json(db.findAll());
}

function getOrder(req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) return res.status(400).json({ erro: 'id inválido' });
  const order = db.findById(id);
  if (!order) return res.status(404).json({ erro: 'pedido não encontrado' });
  return res.status(200).json(order);
}

module.exports = { createOrder, listOrders, getOrder };
