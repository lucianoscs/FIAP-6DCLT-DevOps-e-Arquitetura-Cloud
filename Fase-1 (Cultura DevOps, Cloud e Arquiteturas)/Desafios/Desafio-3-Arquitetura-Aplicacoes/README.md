# Desafio 3 (Arquitetura de Aplicações): Microsserviços assíncronos

Desafio da **Fase-1 (Cultura DevOps, Cloud e Arquiteturas)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**, disciplina **Arquitetura de Aplicações**.

O enunciado pede um fluxo de projeto que demonstre **arquitetura assíncrona** com pelo menos 2 microsserviços (ServiceOrder e ServicePayment), cada um em sua pasta, com um README de objetivo e tecnologias. Esta pasta reúne a entrega e os 3 laboratórios de aula que levam até ela: monolito → microsserviços → comunicação síncrona e assíncrona.

## Conteúdo

| Item | O que é | Como rodar |
|---|---|---|
| [microservices-async-demo](microservices-async-demo/) | **Entrega do desafio**: ServiceOrder e ServicePayment em Node.js, integrados por RabbitMQ, um banco por serviço, idempotência e dead-letter queue | Docker Compose |
| [1a-lab-investimentos-monolitico](1a-lab-investimentos-monolitico/) | Sistema de Investimentos na versão monolítica | Vagrant |
| [1b-lab-investimentos-microservicos](1b-lab-investimentos-microservicos/) | O mesmo sistema decomposto em API Gateway + 5 microsserviços | Vagrant |
| [1c-lab-gateway-sync-async](1c-lab-gateway-sync-async/) | API Gateway, comunicação síncrona (REST) e assíncrona (RabbitMQ) | Vagrant |
| [docs/](docs/Desafio-3_Projeto_Microservicos_Assincronos.pdf) | Documento do projeto: arquitetura, eventos, boas práticas, trechos do código e testes executados | PDF |

## Entrega rápida

```bash
cd microservices-async-demo
```

```bash
docker compose up -d --build
```

```bash
curl -X POST http://localhost:3001/orders -H "Content-Type: application/json" -d '{"cliente":"Maria","valor":250}'
```

O pedido volta na hora como `pendente` e, cerca de 2 s depois, `GET http://localhost:3001/orders` mostra `pago`. O passo a passo completo está no [README do projeto](microservices-async-demo/README.md).

## Pré-requisitos

- **Entrega**: Docker Desktop (ou Docker Engine) com Docker Compose v2.
- **Labs**: VirtualBox e Vagrant. Rode **um lab por vez**: eles usam as mesmas portas (3000, 8080) e cada VM reserva de 4 a 6 GB de RAM.

## Créditos

Enunciado: FIAP, disciplina Arquitetura de Aplicações (Prof. Thiago Adriano). O código das aplicações dos labs vem dos repositórios da FIAP ([DCLT-arquiteturas](https://github.com/FIAP/DCLT-arquiteturas) e [FIAP-DCLT-arquiteturas](https://github.com/FIAP/FIAP-DCLT-arquiteturas)), clonado durante o provisionamento. Aqui ficam só o Vagrantfile, o `provision.sh` e os guias.
Atividade individual de fixação de conteúdo (não vale nota).
