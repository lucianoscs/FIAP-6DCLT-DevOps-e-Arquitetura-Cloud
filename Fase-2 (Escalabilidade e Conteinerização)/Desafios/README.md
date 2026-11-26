# Desafios - Fase-2 (Escalabilidade e Conteinerização)

A fase tem **5 desafios** e **1 Tech Challenge** (em [TechChallenge](../TechChallenge/)).
Cada desafio fica em uma subpasta própria, numerada na ordem da fase (`Desafio-<n>-<tema>`), com `README.md`, `infra/` e `docs/`.

| Nº | Desafio | Descrição | Guia |
|---|---|---|---|
| 1 | [Desafio-1-Docker-Meteora-Backend](Desafio-1-Docker-Meteora-Backend/) | Conteinerização da API Meteora (NestJS, Prisma e PostgreSQL) com Dockerfile multi-stage, Docker Compose e dois ambientes separados (lab e prod), testes de validação por ambiente e checklist de boas práticas e segurança. | [PDF](Desafio-1-Docker-Meteora-Backend/docs/Desafio_Docker_Meteora_Backend.pdf) · [HTML com 📋 Copiar](Desafio-1-Docker-Meteora-Backend/docs/Desafio_Docker_Meteora_Backend.html) |
| 2 | [Desafio-2-Kubernetes-Basico](Desafio-2-Kubernetes-Basico/) | Cluster Kubernetes local multi-nó com KIND (principal) e Minikube (aprendizagem): frontend NGINX com 3 réplicas e backend Redis, ConfigMap como volume, Secret como variável de ambiente, requests/limits, liveness/readiness probes, Services ClusterIP e NodePort, Ingress opcional, testes de validação e de resiliência. | [PDF](Desafio-2-Kubernetes-Basico/docs/Desafio_Kubernetes_Basico.pdf) · [HTML com 📋 Copiar](Desafio-2-Kubernetes-Basico/docs/Desafio_Kubernetes_Basico.html) |
| 3 | _a publicar_ | | |
| 4 | _a publicar_ | | |
| 5 | _a publicar_ | | |

## Guias (PDF e HTML)

Os guias seguem o mesmo modelo do Tech Challenge da fase: cada comando aparece em um bloco escuro com o terminal indicado no canto
(ex.: **PowerShell (Windows)**) e um botão amarelo **📋 Copiar**. No HTML, o botão copia o comando; no PDF, o ícone **📋 copiar** abre o HTML no mesmo comando.

A fonte de cada guia é `docs/fonte/guia.html` do desafio. Depois de editá-la (ou os arquivos de `infra/`, que entram no guia automaticamente),
gere o PDF e o HTML nesta pasta (requer Node.js 18+ e Chrome ou Edge):

```powershell
node _gerador/gerar-guias.mjs
```

Para gerar só um desafio, acrescente o número (`1` ou `2`). Os ícones 📋 do PDF abrem o HTML pelo caminho absoluto desta máquina: se a pasta mudar de lugar, gere de novo.
