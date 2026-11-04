-- CloudAWSPizza - tabela de pedidos (RDS MySQL, banco "pizzaria")
-- Executar na EC2:  mysql -h <ENDPOINT-DO-RDS> -u adminpizza -p pizzaria < pedidos.sql
-- A senha e pedida no prompt: nunca grave a senha neste arquivo.

CREATE TABLE IF NOT EXISTS pedidos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  cliente VARCHAR(100) NOT NULL,
  sabor VARCHAR(50) NOT NULL,
  valor DECIMAL(8,2) NOT NULL,
  status VARCHAR(20) DEFAULT 'RECEBIDO',
  criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO pedidos (cliente, sabor, valor) VALUES ('Maria', 'Margherita', 49.90);

SELECT * FROM pedidos;
