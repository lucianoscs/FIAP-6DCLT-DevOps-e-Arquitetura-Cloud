# Desafio 1 (Docker): Meteora Backend

Laboratório da **Fase-2 (Escalabilidade e Conteinerização)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**.
Containeriza a API **Meteora Backend** (NestJS + Prisma + PostgreSQL) com **Docker** e **Docker Compose**, em dois ambientes separados:

| | LAB (desenvolvimento) | PROD (teste local de produção) |
|---|---|---|
| Projeto Compose | `meteora-lab` | `meteora-prod` |
| Containers | `meteora-lab-api`, `meteora-lab-postgres` | `meteora-prod-api`, `meteora-prod-postgres` |
| Porta da API | 3000 (Apollo Sandbox em `/graphql`) | 3001 (use POST; navegador mostra erro CSRF, esperado) |
| Banco no host | porta 5432 | sem porta publicada (rede interna) |
| Credenciais | `.env` | secret `secrets/db_password.txt` |
| Hardening | usuário `node` | 1 CPU / 512 MB, `cap_drop: ALL`, `no-new-privileges`, logs rotacionados |

Os dois ambientes rodam **ao mesmo tempo**, sem conflito (nomes de projeto, containers, imagens, redes, volumes e portas distintos).

## O que há aqui

```
Desafio-1-Docker-Meteora-Backend/
├── README.md
├── infra/
│   ├── Dockerfile                 # multi-stage: base, deps, build, tools, prod-deps, runner
│   ├── docker-compose.yml         # ambiente LAB
│   ├── docker-compose.prod.yml    # override do ambiente PROD
│   ├── criar-arquivos.ps1         # cria .dockerignore, .env e o secret do prod
│   ├── .dockerignore
│   └── .env.example
└── docs/
    ├── Desafio_Docker_Meteora_Backend.pdf   # guia passo a passo completo (lab, prod, testes, checklist)
    ├── Desafio_Docker_Meteora_Backend.html  # mesmo guia em HTML, com botão 📋 Copiar em cada comando
    └── fonte/guia.html                      # fonte do guia (gerado por ../_gerador/gerar-guias.mjs)
```

> Este repositório **não** contém o código-fonte da API. O projeto de origem é
> [viniciosneves/fiap-docker-desafio](https://github.com/viniciosneves/fiap-docker-desafio): clone-o e copie os arquivos de `infra/` para a raiz dele.

## Pré-requisitos

- Windows 11, **PowerShell** (5.1 ou 7+), **Git for Windows**
- **Docker Desktop** com WSL 2 (Docker Compose v2.24 ou superior)

## Uso rápido (PowerShell)

```powershell
# 1) projeto de origem
git clone https://github.com/viniciosneves/fiap-docker-desafio.git
cd fiap-docker-desafio

# 2) copie os arquivos de infra/ deste repositório para a raiz do projeto, depois:
powershell -ExecutionPolicy Bypass -File .\criar-arquivos.ps1

# 3) LAB: banco, imagens, migrations, seed e API
docker compose up -d postgres
docker compose --profile tools build
docker compose run --rm tools npx prisma migrate dev
docker compose run --rm tools npx prisma db seed
docker compose up -d
# navegador: http://localhost:3000/graphql

# 4) PROD (ao lado do lab)
docker compose -f docker-compose.yml -f docker-compose.prod.yml --profile tools build
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d postgres
docker compose -f docker-compose.yml -f docker-compose.prod.yml run --rm tools npx prisma migrate deploy
docker compose -f docker-compose.yml -f docker-compose.prod.yml run --rm tools npx prisma db seed
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
# API: http://localhost:3001/graphql (consulte por POST)
```

Os passos explicados, os **testes de validação** de cada ambiente, o checklist de boas práticas e segurança e o troubleshooting estão em
[`docs/Desafio_Docker_Meteora_Backend.pdf`](docs/Desafio_Docker_Meteora_Backend.pdf) e na versão [HTML com 📋 Copiar](docs/Desafio_Docker_Meteora_Backend.html) (os ícones 📋 do PDF abrem o HTML no comando certo).

Para regerar o PDF e o HTML após editar o guia (`docs/fonte/guia.html`) ou os arquivos de `infra/`, na pasta `Desafios`: `node _gerador/gerar-guias.mjs 1` (Node 18+ e Chrome ou Edge).

## Segurança

- As senhas deste repositório (`meteora_password`, `meteora_prod_password`) são **apenas de laboratório**.
- O `.env` e a pasta `secrets/` **não são versionados** (veja o `.gitignore` da raiz). Use sempre senhas próprias e fortes fora do laboratório.

## Créditos

Projeto-base e enunciado: FIAP (Aula 6 - Boas práticas, segurança e troubleshooting) e
[viniciosneves/fiap-docker-desafio](https://github.com/viniciosneves/fiap-docker-desafio).
Atividade individual de fixação de conteúdo (não vale nota).
