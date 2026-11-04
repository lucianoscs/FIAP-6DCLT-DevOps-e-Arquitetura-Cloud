# Lab 1a: Sistema de Investimentos (monolito)

Ambiente local, em VM Vagrant, para executar a versão **monolítica** do Sistema de Investimentos usado em aula (Node.js + PostgreSQL + Adminer em Docker Compose). É a base de comparação com a versão em microsserviços do [Lab 1b](../1b-lab-investimentos-microservicos/).

| Item | Valor |
|---|---|
| VM | Ubuntu 22.04 (`ubuntu/jammy64`), 4 GB de RAM, 2 vCPUs |
| IP host-only | `192.168.56.75` |
| Código da aplicação | clonado de [FIAP/DCLT-arquiteturas](https://github.com/FIAP/DCLT-arquiteturas) (`sistema-investimentos`) em `/var/www/sistema-investimentos` |
| Portas | `3000` aplicação · `8080` Adminer · `5432` PostgreSQL |

O `provision.sh` instala Docker, Node.js 20 e Python 3, clona o projeto, roda `npm install` e desativa automaticamente o `POSTGRES_HOST_AUTH_METHOD: trust` do `docker-compose.yml` para o Adminer autenticar.

## Executar

Pré-requisitos: VirtualBox e Vagrant. Na pasta deste lab:

```bash
vagrant up
```

```bash
vagrant ssh -c "cd /var/www/sistema-investimentos && docker compose up -d"
```

Acesse http://localhost:3000 (aplicação) e http://localhost:8080 (Adminer). As credenciais de laboratório do banco estão no guia.

Passo a passo completo, com os testes de validação: [docs/Lab_Validacao_Ambiente_Monolito.pdf](docs/Lab_Validacao_Ambiente_Monolito.pdf).

Para encerrar: `vagrant halt` (desliga) ou `vagrant destroy -f` (remove a VM).
