// Banco próprio do ServicePayment (SQLite nativo do Node.js, módulo node:sqlite).
const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');

let db;

function init(dbPath = process.env.DB_PATH || './data/payments.db') {
  fs.mkdirSync(path.dirname(dbPath), { recursive: true });
  db = new DatabaseSync(dbPath);
  // order_id UNIQUE: impede dois pagamentos para o mesmo pedido (reforça a idempotência)
  db.exec(`
    CREATE TABLE IF NOT EXISTS payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_id INTEGER NOT NULL UNIQUE,
      valor REAL NOT NULL,
      status TEXT NOT NULL,
      motivo TEXT,
      processado_em TEXT NOT NULL
    )
  `);
}

function insertPayment({ orderId, valor, status, motivo }) {
  db.prepare('INSERT INTO payments (order_id, valor, status, motivo, processado_em) VALUES (?, ?, ?, ?, ?)')
    .run(orderId, valor, status, motivo, new Date().toISOString());
  return findByOrderId(orderId);
}

const findAll = () => db.prepare('SELECT * FROM payments ORDER BY id').all();
const findByOrderId = (orderId) => db.prepare('SELECT * FROM payments WHERE order_id = ?').get(orderId);

module.exports = { init, insertPayment, findAll, findByOrderId };
