# Desafio 2 (Kubernetes): cluster local com KIND e Minikube

Laboratório da **Fase-2 (Escalabilidade e Conteinerização)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**.
Provisiona um cluster Kubernetes local com **múltiplos nós** e implanta uma arquitetura web simples: **frontend NGINX** (3 réplicas) e **backend Redis**, usando ConfigMap, Secret, requests/limits, probes e Services.
O mesmo conjunto de manifestos roda em dois ambientes:

| | KIND (principal) | Minikube (aprendizagem) |
|---|---|---|
| Cluster | `desafio2` (contexto `kind-desafio2`) | perfil `desafio2-minikube` |
| Nós | 1 control-plane + 2 workers (`kind-config.yaml`) | 3 nós (`--nodes=3`) |
| Acesso ao frontend | `http://localhost:8080` (NodePort 30080 via `extraPortMappings`) | `minikube service frontend -n desafio2 -p desafio2-minikube --url` |
| Ingress (opcional) | `http://localhost:8081` | addon `ingress` + `minikube tunnel` |
| Remover | `kind delete cluster --name desafio2` | `minikube delete -p desafio2-minikube` |

## O que há aqui

```
Desafio-2-Kubernetes-Basico/
├── README.md
├── .gitignore                       # mantém o enunciado da FIAP fora do Git
├── infra/
│   ├── kind-config.yaml                 # cluster KIND: 1 control-plane + 2 workers, portas 8080/8081
│   ├── k8s/                             # manifestos da aplicação (kubectl apply -f .)
│   │   ├── 00-namespace.yaml
│   │   ├── 01-configmap-frontend-html.yaml    # index.html montado como volume no NGINX
│   │   ├── 02-configmap-frontend-nginx.yaml   # default.conf (SSI, /healthz, X-Pod-Name)
│   │   ├── 03-secret-backend.yaml             # senha do Redis (somente laboratório)
│   │   ├── 04-deployment-backend.yaml         # Redis com senha, probes, limits, não-root
│   │   ├── 05-service-backend.yaml            # ClusterIP 6379 (DNS interno)
│   │   ├── 06-deployment-frontend.yaml        # NGINX, 3 réplicas, probes, limits, spread
│   │   ├── 07-service-frontend.yaml           # NodePort 30080
│   │   └── 08-pdb-frontend.yaml               # PodDisruptionBudget (minAvailable 2)
│   └── extras/
│       ├── ingress-frontend.yaml        # opcional: Ingress (exige Ingress Controller)
│       └── metrics-server-kind-patch.yaml   # opcional: metrics-server no KIND (kubectl top / Headlamp)
└── docs/
    ├── Desafio_Kubernetes_Basico.pdf    # guia passo a passo completo (KIND, Minikube, testes, checklist)
    ├── Desafio_Kubernetes_Basico.html   # mesmo guia em HTML, com botão 📋 Copiar em cada comando
    └── fonte/guia.html                  # fonte do guia (gerado por ../_gerador/gerar-guias.mjs)
```

## Pré-requisitos

- Windows 11, **PowerShell** (5.1 ou 7+)
- **Docker Desktop** com WSL 2
- **kubectl**, **kind** e **minikube** (`winget install -e --id Kubernetes.kubectl`, `Kubernetes.kind`, `Kubernetes.minikube`)

## Uso rápido (PowerShell, na pasta `infra`)

```powershell
# KIND (principal)
kind create cluster --config kind-config.yaml
kubectl get nodes                       # 3 nós Ready
cd k8s
kubectl apply -f .
kubectl -n desafio2 rollout status deployment/frontend
Start-Process http://localhost:8080     # "Esta página está rodando no Kubernetes!"

# Minikube (aprendizagem) - mesmos manifestos
minikube start -p desafio2-minikube --driver=docker --nodes=3 --cpus=2 --memory=2048
kubectl apply -f .
minikube service frontend -n desafio2 -p desafio2-minikube --url
```

Os passos explicados, os **testes de validação** (T1 a T13), os **testes de resiliência** (exclusão de pod, drain, falha e exclusão de nó), a Parte opcional de Ingress, o checklist de boas práticas e segurança e o troubleshooting estão em
[`docs/Desafio_Kubernetes_Basico.pdf`](docs/Desafio_Kubernetes_Basico.pdf) e na versão [HTML com 📋 Copiar](docs/Desafio_Kubernetes_Basico.html) (os ícones 📋 do PDF abrem o HTML no comando certo).

Para regerar o PDF e o HTML após editar o guia (`docs/fonte/guia.html`) ou os manifestos, na pasta `Desafios`: `node _gerador/gerar-guias.mjs 2` (Node 18+ e Chrome ou Edge).

## Segurança

- A senha do Secret (`desafio2-lab-senha`) é **apenas de laboratório**. Fora dele, crie o Secret com
  `kubectl create secret generic backend-secret --from-literal=REDIS_PASSWORD=...` e não o versione.
- As portas do KIND são publicadas apenas em `127.0.0.1`; o backend é exposto só dentro do cluster (ClusterIP).

## Créditos

Enunciado: FIAP (Aula 5 - Probes e Health Checks). Imagens oficiais do Docker Hub: [nginx](https://hub.docker.com/_/nginx) e [redis](https://hub.docker.com/_/redis).
Atividade individual de fixação de conteúdo (não vale nota).
