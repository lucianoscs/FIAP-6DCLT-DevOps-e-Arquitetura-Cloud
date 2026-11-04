# microservices-async-demo

Demonstração de **arquitetura de microsserviços com comunicação assíncrona**: dois serviços independentes, **ServiceOrder** (pedidos) e **ServicePayment** (pagamentos), que se comunicam apenas por eventos em uma fila do **RabbitMQ**.

Entrega do Desafio 3 da disciplina Arquitetura de Aplicações (FIAP-6DCLT - DevOps e Arquitetura Cloud).

## Objetivo

Mostrar, na prática, por que a comunicação assíncrona reduz o acoplamento entre serviços:

- o ServiceOrder **responde na hora** ao cliente (pedido `pendente`), sem esperar o pagamento;
- o ServicePayment processa no seu ritmo e devolve o resultado por evento;
- se o ServicePayment cair, **novos pedidos continuam sendo aceitos** e são pagos quando ele volta.

## Tecnologias

| Camada | Tecnologia |
|---|---|
| APIs REST | Node.js 24 + Express 5 |
| Mensageria | RabbitMQ 4.1 (biblioteca `amqplib`), com painel de gestão |
| Persistência | SQLite nativo do Node.js (`node:sqlite`), **um banco por serviço** |
| Execução local | Docker e Docker Compose |

## Arquitetura

```mermaid
flowchart LR
    C([Cliente]) -->|POST /orders| O[ServiceOrder<br/>porta 3001]
    O --- DBO[(orders.db)]
    O -->|pedido.criado| Q1[[fila pedido.criado]]
    Q1 --> P[ServicePayment<br/>porta 3002]
    Q1 -. mensagem inválida .-> DLQ[[pedido.criado.dlq]]
    P --- DBP[(payments.db)]
    P -->|pagamento.aprovado<br/>pagamento.recusado| X{{exchange pagamentos<br/>topic}}
    X -->|pagamento.*| Q2[[fila service-order.pagamentos]]
    Q2 --> O
    C -->|GET /orders| O
```

| Evento | Publicado por | Consumido por | Efeito |
|---|---|---|---|
| `pedido.criado` (fila) | ServiceOrder, ao criar o pedido | ServicePayment | processa o pagamento |
| `pagamento.aprovado` (exchange `pagamentos`) | ServicePayment | ServiceOrder | pedido passa a `pago` |
| `pagamento.recusado` (exchange `pagamentos`) | ServicePayment | ServiceOrder | pedido passa a `recusado` |

Regra simulada de pagamento: aprova até **R$ 1.000,00** e recusa acima disso, com 2 s de processamento. Os dois valores são configuráveis no `docker-compose.yml`.

## Estrutura

```
microservices-async-demo/
├── docker-compose.yml          # RabbitMQ + os 2 serviços
├── .env.example                # usuário/senha do RabbitMQ (laboratório)
├── service-order/
│   ├── Dockerfile
│   ├── package.json
│   └── src/
│       ├── app.js                       # API e inicialização
│       ├── routes/orders.routes.js      # POST /orders, GET /orders, GET /orders/:id
│       ├── controllers/orders.controller.js
│       ├── db/orders.db.js              # banco do ServiceOrder
│       └── events/
│           ├── broker.js                # conexão e topologia do RabbitMQ
│           ├── publisher.js             # publica pedido.criado
│           └── consumer.js              # consome pagamento.aprovado/recusado
└── service-payment/
    ├── Dockerfile
    ├── package.json
    └── src/
        ├── app.js                       # API de consulta e inicialização
        ├── services/payment.service.js  # regra de pagamento + idempotência
        ├── db/payments.db.js            # banco do ServicePayment
        └── events/
            ├── broker.js
            ├── consumer.js              # consome pedido.criado
            └── publisher.js             # publica o resultado
```

## Como executar

Pré-requisito: Docker Desktop (ou Docker Engine) com Docker Compose v2.

```bash
docker compose up -d --build
```

```bash
docker compose ps
```

Aguarde os 3 serviços aparecerem como `healthy`.

| Endereço | O que é |
|---|---|
| http://localhost:3001 | ServiceOrder |
| http://localhost:3002 | ServicePayment |
| http://localhost:15672 | Painel do RabbitMQ (usuário `demo`, senha `demo`) |

## Endpoints

**ServiceOrder (3001)**

| Método | Rota | Resposta |
|---|---|---|
| POST | `/orders` | `201` com o pedido `pendente`; `400` se `cliente`/`valor` forem inválidos; `503` se a mensageria estiver fora |
| GET | `/orders` | `200` com todos os pedidos e seus status (`pendente`, `pago`, `recusado`) |
| GET | `/orders/:id` | `200` com o pedido; `404` se não existir |
| GET | `/health` | `200` quando conectado ao RabbitMQ |

**ServicePayment (3002)**: não tem endpoint para criar pagamento, porque a entrada dele é a fila.

| Método | Rota | Resposta |
|---|---|---|
| GET | `/payments` | `200` com os pagamentos processados |
| GET | `/payments/:orderId` | `200` com o pagamento do pedido; `404` se ainda não processado |
| GET | `/health` | `200` quando conectado ao RabbitMQ |

## Testando o fluxo

**1. Criar um pedido que será aprovado e outro que será recusado**

```bash
curl -X POST http://localhost:3001/orders -H "Content-Type: application/json" -d '{"cliente":"Maria","valor":250}'
```

```bash
curl -X POST http://localhost:3001/orders -H "Content-Type: application/json" -d '{"cliente":"Joao","valor":1500}'
```

A resposta é imediata: `201` com `"status":"pendente"`.

**2. Consultar logo depois e de novo após ~3 segundos**

```bash
curl http://localhost:3001/orders
```

Primeiro os dois aparecem `pendente`; depois, `pago` e `recusado`.

**3. Ver o processamento nos logs**

```bash
docker compose logs -f service-payment service-order
```

**4. Desacoplamento temporal: derrubar o ServicePayment e continuar criando pedidos**

```bash
docker compose stop service-payment
```

```bash
curl -X POST http://localhost:3001/orders -H "Content-Type: application/json" -d '{"cliente":"Ana","valor":80}'
```

```bash
docker compose start service-payment
```

O pedido é aceito mesmo com o pagamento fora do ar. Ele espera na fila e vira `pago` quando o serviço volta.

No PowerShell, use `curl.exe` e escape as aspas do JSON, ou use `Invoke-RestMethod`:

```powershell
Invoke-RestMethod -Method Post -Uri http://localhost:3001/orders -ContentType "application/json" -Body '{"cliente":"Maria","valor":250}'
```

**Encerrar** (o `-v` apaga também os bancos e as filas):

```bash
docker compose down -v
```

## Boas práticas aplicadas

- **Banco por serviço**: `orders.db` e `payments.db` são independentes; um serviço nunca lê o banco do outro.
- **Idempotência**: o ServicePayment verifica se o pedido já foi pago antes de processar (e `order_id` é `UNIQUE`), então um evento reentregue não gera cobrança duplicada.
- **Entrega confiável**: filas e mensagens persistentes, *publisher confirms* (`waitForConfirms`) e `ack` só depois de gravar e publicar o resultado.
- **Dead-letter queue**: mensagens inválidas vão para `pedido.criado.dlq` em vez de travar a fila.
- **Status HTTP corretos**: `201`, `400`, `404` e `503`, sem mascarar erro como `200`.
- **Imagens enxutas e seguras**: `npm ci --omit=dev`, usuário sem privilégios (`node`) e `HEALTHCHECK`.

## Limitações e próximos passos

- Se o RabbitMQ cair entre gravar e publicar, o ServiceOrder desfaz o pedido e responde `503`. Em produção, o padrão **Transactional Outbox** garante a publicação sem perder o pedido.
- Um **API Gateway** na frente dos dois serviços, **retry com backoff** antes da DLQ e **tracing distribuído** (OpenTelemetry) são as evoluções naturais.
- As credenciais `demo/demo` são de laboratório; fora dele, use um `.env` próprio (veja `.env.example`).
