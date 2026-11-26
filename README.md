# FIAP-6DCLT - DevOps e Arquitetura Cloud

[![CI](https://github.com/lucianoscs/FIAP-6DCLT-DevOps-e-Arquitetura-Cloud/actions/workflows/ci.yml/badge.svg)](https://github.com/lucianoscs/FIAP-6DCLT-DevOps-e-Arquitetura-Cloud/actions/workflows/ci.yml)
[![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue.svg)](LICENSE)

Repositório de estudos e entregas da pós-graduação **FIAP-6DCLT - DevOps e Arquitetura Cloud**, organizado por fases.
Cada fase possui as pastas **Desafios** (atividades de laboratório) e **TechChallenge** (projeto da fase).

| Fase | Desafios | Tech Challenge |
|---|---|---|
| [Fase-1 (Cultura DevOps, Cloud e Arquiteturas)](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/>) | [Desafios](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/>) | [TechChallenge](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/TechChallenge/>) |
| [Fase-2 (Escalabilidade e Conteinerização)](<Fase-2 (Escalabilidade e Conteinerização)/>) | [Desafios](<Fase-2 (Escalabilidade e Conteinerização)/Desafios/>) | [TechChallenge](<Fase-2 (Escalabilidade e Conteinerização)/TechChallenge/>) |
| [Fase-3 (Automação e Segurança na Cloud)](<Fase-3 (Automação e Segurança na Cloud)/>) | [Desafios](<Fase-3 (Automação e Segurança na Cloud)/Desafios/>) | [TechChallenge](<Fase-3 (Automação e Segurança na Cloud)/TechChallenge/>) |
| [Fase-4 (Observabilidade e Monitoramento)](<Fase-4 (Observabilidade e Monitoramento)/>) | [Desafios](<Fase-4 (Observabilidade e Monitoramento)/Desafios/>) | [TechChallenge](<Fase-4 (Observabilidade e Monitoramento)/TechChallenge/>) |
| [Fase-5 (Multicloud, Custos e IA)](<Fase-5 (Multicloud, Custos e IA)/>) | [Desafios](<Fase-5 (Multicloud, Custos e IA)/Desafios/>) | [TechChallenge](<Fase-5 (Multicloud, Custos e IA)/TechChallenge/>) |

## Conteúdo publicado

| Fase | Item | Descrição |
|---|---|---|
| Fase-1 | [Desafio-1-Cultura-DevOps-TechNova](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/Desafio-1-Cultura-DevOps-TechNova/>) | Plano estratégico de implantação da cultura DevOps em uma fintech fictícia: diagnóstico, objetivos, plano de ações, ferramentas, governança e métricas DORA. |
| Fase-1 | [Desafio-2-Arquitetura-Cloud-InovaSolucoes](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/Desafio-2-Arquitetura-Cloud-InovaSolucoes/>) | Proposta de arquitetura AWS para um e-commerce global: modelos de serviço, VPC multi-AZ, multi-região com DR, segurança, FinOps e Well-Architected, com diagrama. |
| Fase-1 | [Desafio-3-Arquitetura-Aplicacoes](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/Desafio-3-Arquitetura-Aplicacoes/>) | Microsserviços assíncronos (ServiceOrder e ServicePayment com RabbitMQ e Docker Compose) e 3 labs Vagrant de monolito, microsserviços e gateway síncrono/assíncrono. |
| Fase-1 | [Desafio-4-AWS-CloudAWSPizza](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/Desafio-4-AWS-CloudAWSPizza/>) | Migração do sistema de pedidos de uma pizzaria para a AWS (Learner Lab): VPC, EC2, RDS MySQL privado, S3, IAM, Lambda e alarmes no CloudWatch, pelo Console. |
| Fase-1 | [TechChallenge-ToggleMaster](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/TechChallenge/TechChallenge-ToggleMaster/>) | Tech Challenge em grupo: MVP monolítico de feature flags (Flask + PostgreSQL) executado localmente e publicado manualmente na AWS (VPC, EC2, RDS privado, Security Groups), com 12-Factor App, custos e vídeo. |
| Fase-2 | [Desafio-1-Docker-Meteora-Backend](<Fase-2 (Escalabilidade e Conteinerização)/Desafios/Desafio-1-Docker-Meteora-Backend/>) | Docker, Docker Compose e Dockerfile multi-stage para a API Meteora (NestJS, Prisma e PostgreSQL), com ambientes lab e prod separados. |
| Fase-2 | [Desafio-2-Kubernetes-Basico](<Fase-2 (Escalabilidade e Conteinerização)/Desafios/Desafio-2-Kubernetes-Basico/>) | Cluster Kubernetes local multi-nó com KIND e Minikube: NGINX (3 réplicas) e Redis com ConfigMap, Secret, requests/limits, probes, Services e testes de resiliência. |

## Como navegar

1. Abra a fase desejada e a pasta **Desafios** ou **TechChallenge**.
2. Os desafios são numerados na ordem da fase (`Desafio-<n>-<tema>`): a Fase-1 tem 4 desafios, a Fase-2 tem 5 e as Fases 3, 4 e 5 têm 4 cada; todas têm 1 Tech Challenge.
3. Cada desafio tem um **README.md**, a pasta **infra/** (arquivos executáveis) e a pasta **docs/** (guia em PDF).
4. Não há segredos neste repositório: os valores de exemplo são de laboratório. Veja o **.gitignore**.

## Integração contínua

A cada push, o [GitHub Actions](.github/workflows/ci.yml) executa:

- **ShellCheck** em todos os scripts `.sh` (provisionamento dos labs e comandos da EC2);
- **Teste de ponta a ponta** do [microservices-async-demo](<Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/Desafio-3-Arquitetura-Aplicacoes/microservices-async-demo/>): sobe RabbitMQ, ServiceOrder e ServicePayment com Docker Compose e confere pedidos pagos, recusados, validação (400) e recurso inexistente (404).

O mesmo teste roda localmente com Docker:

```bash
bash .github/scripts/teste-fluxo-microsservicos.sh "Fase-1 (Cultura DevOps, Cloud e Arquiteturas)/Desafios/Desafio-3-Arquitetura-Aplicacoes/microservices-async-demo"
```

## Licença

Código e documentação de autoria própria sob a licença [MIT](LICENSE). Os enunciados e o código das aplicações usadas nos labs pertencem à FIAP e aos autores originais, citados em cada desafio, e não são redistribuídos aqui.
