// Banco próprio do ServiceOrder (SQLite nativo do Node.js, módulo node:sqlite).
const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');

let db;

function init(dbPath = process.env.DB_PATH || './data/orders.db') {
  fs.mkdirSync(path.dirname(dbPath), { recursive: true });
  db = new DatabaseSync(dbPath);
  db.exec(`
    CREATE TABLE IF NOT EXISTS orders (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cliente TEXT NOT NULL,
      valor REAL NOT NULL,
      status TEXT NOT NULL,
      criado_em TEXT NOT NULL,
      atualizado_em TEXT NOT NULL
    )
  `);
}

function insertOrder({ cliente, valor }) {
  const agora = new Date().toISOString();
  const r = db
    .prepare('INSERT INTO orders (cliente, valor, status, criado_em, atualizado_em) VALUES (?, ?, ?, ?, ?)')
    .run(cliente, valor, 'pendente', agora, agora);
  return findById(Number(r.lastInsertRowid));
}

const findAll = () => db.prepare('SELECT * FROM orders ORDER BY id').all();
const findById = (id) => db.prepare('SELECT * FROM orders WHERE id = ?').get(id);
const deleteById = (id) => db.prepare('DELETE FROM orders WHERE id = ?').run(id);

function updateStatus(id, status) {
  const r = db
    .prepare('UPDATE orders SET status = ?, atualizado_em = ? WHERE id = ?')
    .run(status, new Date().toISOString(), id);
  return r.changes > 0;
}

module.exports = { init, insertOrder, findAll, findById, deleteById, updateStatus };
