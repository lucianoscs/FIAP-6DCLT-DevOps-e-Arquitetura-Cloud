# Desafio 2 (Arquitetura Cloud): Proposta InovaSoluções Tech

Desafio da **Fase-1 (Cultura DevOps, Cloud e Arquiteturas)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**, disciplina **Arquitetura Cloud**.
Proposta de arquitetura na **AWS** para a plataforma global de e-commerce da startup fictícia **InovaSoluções Tech**, que precisa de alta disponibilidade, escala para picos como a Black Friday, segurança para dados de pagamento, custo controlado e baixa latência em vários continentes.

Este desafio é um **documento** (proposta com diagrama): não há código nem pasta `infra/`.

![Diagrama da arquitetura](docs/Diagrama_Arquitetura_InovaSolucoes.png)

## Pontos pedidos no desafio e onde estão na proposta

| Ponto do enunciado | Seção | Destaques |
|---|---|---|
| 1. Provedor de nuvem principal | 1 | AWS (portfólio, presença global, maturidade em e-commerce, compliance PCI-DSS); AWS-first, com multicloud só para SaaS de pagamento/antifraude e backup independente |
| 2. Modelos de serviço | 2 | Tabela componente → modelo → serviço (S3+CloudFront, ECS/Fargate, Cognito, Lambda, gateway de pagamento SaaS, Aurora/DynamoDB) e matriz de responsabilidade compartilhada por modelo |
| 3. Infraestrutura | 3 | Contêineres, serverless e EC2 pontual; S3/EBS/EFS; VPC com sub-redes pública, de aplicação e de dados, NAT por AZ e VPC Endpoints; Aurora, DynamoDB, Redshift e ElastiCache; ALB (L7) e NLB (L4) |
| 4. Escalabilidade e alta disponibilidade | 4 | Escala horizontal com Auto Scaling, preparação para a Black Friday, 3 AZs por região, Route 53 por latência e DR Warm Standby (RPO ≤ 1 min, RTO ≤ 30 min) |
| 5. Segurança | 5 | IAM com privilégio mínimo e MFA, KMS, tokenização de cartões, Secrets Manager, Security Groups, NACLs, WAF, Shield, CloudTrail, GuardDuty e responsabilidade compartilhada |
| 6. Custos e governança | 6 | Right-sizing, Savings Plans, instâncias reservadas, Spot, serverless, ciclo de vida no S3, Budgets; tags obrigatórias via IaC, Organizations, SCPs e AWS Config |
| 7. Well-Architected Framework | 7 | Os 5 pilares pedidos, mais Sustentabilidade, e os trade-offs entre eles |

## O que há aqui

```
Desafio-2-Arquitetura-Cloud-InovaSolucoes/
├── README.md
└── docs/
    ├── Desafio-2_Proposta_Arquitetura_Cloud_InovaSolucoes.pdf   # proposta completa (8 páginas)
    └── Diagrama_Arquitetura_InovaSolucoes.png                   # diagrama da arquitetura
```

## Créditos

Enunciado: FIAP, disciplina Arquitetura Cloud. Empresa fictícia criada para o estudo de caso.
Atividade individual de fixação de conteúdo (não vale nota).
