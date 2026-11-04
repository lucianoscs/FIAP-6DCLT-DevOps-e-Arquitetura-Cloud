# Lab local: ToggleMaster (monolito) em VM Vagrant

Ambiente para a primeira etapa do Tech Challenge: rodar o `toggle-master-monolith` localmente, entender seu funcionamento e validar a API antes do deploy na AWS.

| Item | Valor |
|---|---|
| VM | Ubuntu 22.04 (`ubuntu/jammy64`), 2 GB de RAM, 2 vCPUs |
| IP host-only | `192.168.56.200` |
| Código | clonado de [lucianoscs/toggle-master-monolith](https://github.com/lucianoscs/toggle-master-monolith), fork do [original](https://github.com/dougls/toggle-master-monolith) (troque com a variável `TOGGLE_REPO_URL`) |
| Serviços | `app` (Flask + Gunicorn, porta `5000`) e `db` (PostgreSQL 13), via Docker Compose |

O `provision.sh` instala Docker, clona o projeto e registra o commit usado. Sem alterar nenhum arquivo do projeto, ele adiciona `restart: unless-stopped` via `docker-compose.override.yaml`. Depois, sobe os containers (repetindo o build em caso de falha de rede) e valida `/health` e `GET /flags`, que confirma a conexão com o banco.

## Executar

Pré-requisitos: VirtualBox e Vagrant. Na pasta deste lab:

```bash
vagrant up
```

```bash
curl http://localhost:5000/health
```

```bash
curl -X POST -H "Content-Type: application/json" -d '{"name": "new-feature", "is_enabled": true}' http://localhost:5000/flags
```

```bash
curl http://localhost:5000/flags
```

Passo a passo completo (14 passos: provisionamento, CRUD das flags, persistência, aplicação sem estado, `vagrant reload` e encerramento), com a análise do monolito e dos 12 fatores feita na prática: [docs/Lab_Validacao_ToggleMaster_Monolito_Ambiente-Local.pdf](docs/Lab_Validacao_ToggleMaster_Monolito_Ambiente-Local.pdf).

Para encerrar: `vagrant halt` ou `vagrant destroy -f`.
