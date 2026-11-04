# Desafio 1 (Cultura DevOps): Plano Estratégico TechNova

Desafio da **Fase-1 (Cultura DevOps, Cloud e Arquiteturas)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**, disciplina **Cultura e Fundamentos DevOps**.
Simula a atuação de um consultor DevOps contratado pela **TechNova Soluções Financeiras**, uma fintech fictícia de médio porte (180 colaboradores, 60 em tecnologia) com times de Dev e Ops isolados, deploys manuais quinzenais e pouca visibilidade compartilhada sobre produção.

Este desafio é um **documento** (plano estratégico): não há código nem pasta `infra/`.

## Pilares pedidos no desafio e onde estão no plano

| Pilar do enunciado | Seção do plano | Destaques |
|---|---|---|
| Diagnóstico inicial | 1 | Silos Dev/Ops, deploys manuais, ambientes divergentes, cobertura de testes abaixo de 15%, resistências mapeadas (Ops, liderança de produto, times juniores) |
| Objetivos e benefícios esperados | 2 | Lead time de 3 semanas para 5 dias úteis, deploy diário, cobertura de testes de menos de 15% para 35%, change failure rate abaixo de 15%, MTTR abaixo de 1 h, rollback em menos de 15 min |
| Plano de ações | 3 | 4 ondas trimestrais em 12 meses: fundações e CI/CD piloto; IaC, containers e segredos; observabilidade, SRE e DevSecOps; escala, KPIs DORA e melhoria contínua |
| Ferramentas e tecnologias | 4 | GitHub e GitHub Actions, Terraform, Ansible, Docker e Kubernetes, Prometheus e Grafana, ELK/OpenSearch, Vault, SonarQube e Trivy, Slack e PagerDuty, cada uma justificada |
| Governança e cultura organizacional | 5 | "You build it, you run it", post-mortems sem culpa, sponsor executivo, DevOps champions, error budget, compliance as code e tabela resistência → estratégia de mitigação |
| Métricas de sucesso | 6 | 4 métricas DORA, tempo médio de rollback, cobertura de testes, adoção de IaC e satisfação do time (DevEx), com frequência de medição |

O plano termina com as tendências DevOps de 2026 (AIOps, platform engineering, GitOps, segurança da cadeia de suprimentos, FinOps, OpenTelemetry) e as considerações finais.

## O que há aqui

```
Desafio-1-Cultura-DevOps-TechNova/
├── README.md
└── docs/
    └── Desafio-1_Plano_Estrategico_CulturaDevOps_TechNova.pdf   # plano estratégico completo (8 páginas)
```

## Créditos

Enunciado: FIAP, disciplina Cultura e Fundamentos DevOps. Empresa fictícia criada para o estudo de caso.
Atividade individual de fixação de conteúdo (não vale nota).
