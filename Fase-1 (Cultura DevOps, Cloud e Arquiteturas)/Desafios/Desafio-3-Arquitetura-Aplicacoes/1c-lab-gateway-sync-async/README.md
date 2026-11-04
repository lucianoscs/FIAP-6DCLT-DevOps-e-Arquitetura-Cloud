# Lab 1c: API Gateway, comunicação síncrona e assíncrona

Uma VM Vagrant com os 3 laboratórios da Aula 4, do repositório [FIAP/FIAP-DCLT-arquiteturas](https://github.com/FIAP/FIAP-DCLT-arquiteturas):

| Laboratório | O que demonstra | Portas |
|---|---|---|
| API Gateway (`aula4/api-gateway`) | Ponto único de entrada com autenticação Bearer, rate limiting e roteamento para 3 microsserviços | `8080` gateway · `6001`–`6003` serviços |
| Comunicação síncrona (`aula4/comunicacao-sync`) | Request/response REST: o cliente espera cada resposta | `5003` |
| Comunicação assíncrona (`aula4/comunicacao-async`) | Produtor e consumidor desacoplados por filas no RabbitMQ | `5672` AMQP · `15672` painel |

| Item | Valor |
|---|---|
| VM | Ubuntu 22.04 (`ubuntu/jammy64`), 4 GB de RAM, 2 vCPUs |
| IP host-only | `192.168.56.88` |
| Processos | gateway, 3 microsserviços e servidor síncrono no **PM2** (voltam sozinhos após reinício); RabbitMQ em Docker |

## Executar

Pré-requisitos: VirtualBox e Vagrant. Na pasta deste lab:

```bash
vagrant up
```

Gateway (rota pública de saúde):

```bash
curl http://localhost:8080/health
```

Comunicação assíncrona: dentro da VM (`vagrant ssh`), rode uma vez `npm run setup` em `/var/www/aula4/comunicacao-async`, depois `npm run produtor` e `npm run consumidor` em dois terminais. O painel do RabbitMQ fica em http://localhost:15672 (`guest`/`guest`, credencial padrão da imagem).

Passo a passo completo dos 3 laboratórios: [docs/Lab_Validacao_API_Gateway.pdf](docs/Lab_Validacao_API_Gateway.pdf).

Para encerrar: `vagrant halt` ou `vagrant destroy -f`.
