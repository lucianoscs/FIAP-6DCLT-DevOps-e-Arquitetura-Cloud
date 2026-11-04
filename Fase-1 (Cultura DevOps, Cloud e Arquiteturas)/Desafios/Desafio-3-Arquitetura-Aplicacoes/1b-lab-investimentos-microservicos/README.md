# Lab 1b: Sistema de Investimentos (microsserviços)

Ambiente local, em VM Vagrant, para executar o mesmo Sistema de Investimentos do [Lab 1a](../1a-lab-investimentos-monolitico/), agora decomposto em **API Gateway + 5 microsserviços** (identity, asset, portfolio, transaction e financial), cada um em seu container.

| Item | Valor |
|---|---|
| VM | Ubuntu 22.04 (`ubuntu/jammy64`), 6 GB de RAM, 2 vCPUs |
| IP host-only | `192.168.56.86` |
| Código da aplicação | clonado de [FIAP/FIAP-DCLT-arquiteturas](https://github.com/FIAP/FIAP-DCLT-arquiteturas) (`aula1/sistema-investimentos/microservices`) |
| Portas | `3000` API Gateway (Swagger em `/api-docs`) · `3001`–`3005` microsserviços |

Além de instalar Docker e Node.js 20 e subir os 6 containers, o `provision.sh` corrige três problemas do repositório original, reaplicados a cada provisionamento:

1. **Swagger vazio**: gera a documentação OpenAPI de todas as rotas do Gateway.
2. **POST via Gateway com timeout (408)**: aplica `fixRequestBody` no proxy, porque o `express.json()` consumia o corpo antes do repasse.
3. **Containers que não voltavam após `vagrant reload`**: adiciona `restart: unless-stopped` via `docker-compose.override.yml`.

## Executar

Pré-requisitos: VirtualBox e Vagrant. Na pasta deste lab:

```bash
vagrant up
```

O provisionamento já sobe tudo e espera o Gateway responder. Teste:

```bash
curl http://localhost:3000/services/status
```

Swagger: http://localhost:3000/api-docs

Passo a passo completo, com cadastro, login, ordens de compra e venda via Gateway: [docs/Lab_Validacao_Sistema_Investimentos_Microservices.pdf](docs/Lab_Validacao_Sistema_Investimentos_Microservices.pdf).

Para encerrar: `vagrant halt` ou `vagrant destroy -f`.
