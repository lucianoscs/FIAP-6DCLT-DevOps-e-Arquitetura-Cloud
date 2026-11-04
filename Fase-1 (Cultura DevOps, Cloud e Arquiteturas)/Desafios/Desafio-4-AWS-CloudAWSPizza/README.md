# Desafio 4 (AWS): CloudAWSPizza

Laboratório da **Fase-1 (Cultura DevOps, Cloud e Arquiteturas)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**, disciplina **AWS Academy e Certificações**.
Migra o sistema de pedidos da pizzaria **CloudAWSPizza**, hoje em um servidor físico, para a AWS, usando apenas recursos de baixo custo e o **AWS Academy Learner Lab** (região `us-east-1`, LabRole, sessões de 4 h).
Todo o ambiente é criado **pelo Console da AWS** (sem IaC); a pasta `infra/` guarda os arquivos usados nos passos.

## Requisitos do desafio e como foram atendidos

| Requisito | Solução |
|---|---|
| Arquitetura básica em nuvem para o sistema de pedidos | VPC `10.0.0.0/16`, EC2, RDS, S3, Lambda e CloudWatch, em `us-east-1` |
| EC2 (Amazon Linux ou Ubuntu) como servidor de aplicação | `CloudAWSPizza-Server`, t3.micro, Amazon Linux 2023, Nginx, IMDSv2 |
| Banco RDS (MySQL/PostgreSQL) ou DynamoDB | RDS MySQL `cloudawspizza-db`, db.t3.micro Single-AZ, sem acesso público |
| S3 para estáticos e comprovantes | Bucket privado `cloudawspizza-arquivos-<ID-DA-CONTA>` com `estaticos/` e `comprovantes/`, SSE-S3 e versionamento |
| IAM: só usuários autorizados acessam os recursos | EC2 com `LabInstanceProfile` e Lambda com `LabRole` (sem chaves no servidor); policies de menor privilégio propostas em `infra/iam/` |
| VPC com sub-redes públicas e privadas | 1 pública (EC2) e 2 privadas em 2 AZs (RDS), sem NAT, com Endpoint S3 gratuito |
| CloudWatch: alarme de CPU ou disco | `Alerta-CPU-Alta-Pizza` (CPU >= 80%) com e-mail via SNS; status e disco (CloudWatch Agent) como complemento |
| Lambda de notificação (simulada) de novo pedido | `NotificaNovoPedido` (Python) grava o pedido no CloudWatch Logs; invocada pela EC2 |

> **Decisão de custo:** a EC2 fica na sub-rede pública (SSH só do meu IP, HTTP aberto) para dispensar o NAT Gateway, que não é gratuito. O banco continua em sub-redes privadas. A versão de produção (EC2 privada atrás de ALB, NAT, Multi-AZ, HTTPS) está descrita no guia.

## Arquitetura

```
Internet ──> Internet Gateway ──> Sub-rede pública 10.0.0.0/24 (AZ-a)
                                     └─ EC2 CloudAWSPizza-Server (ec2-pizza-sg: 80 todos, 22 meu IP)
                                          ├─ Endpoint S3 ──> S3 privado (estaticos/, comprovantes/)
                                          ├─ 3306 ──> Sub-rede privada A 10.0.1.0/24 (AZ-a)
                                          │             └─ RDS MySQL (rds-pizza-sg: 3306 só de ec2-pizza-sg)
                                          └─ invoke ──> Lambda NotificaNovoPedido ──> CloudWatch Logs
                                  Sub-rede privada B 10.0.2.0/24 (AZ-b): exigida pelo DB subnet group
CloudWatch (CPU, status, disco) ──> SNS pizza-alertas ──> e-mail do administrador
```

## O que há aqui

```
Desafio-4-AWS-CloudAWSPizza/
├── README.md
├── infra/
│   ├── s3/
│   │   ├── estaticos/index.html                 # página enviada ao bucket e servida pelo Nginx
│   │   └── comprovantes/comprovante-exemplo.txt # comprovante fictício de teste
│   ├── rds/pedidos.sql                          # tabela pedidos + pedido de exemplo
│   ├── lambda/
│   │   ├── lambda_function.py                   # função NotificaNovoPedido
│   │   └── evento-PedidoTeste.json              # evento de teste do console
│   ├── ec2/comandos-ec2.sh                      # comandos da EC2 (Nginx, S3, RDS, Lambda, IAM)
│   ├── cloudwatch/amazon-cloudwatch-agent.json  # métricas de disco e memória (opcional)
│   └── iam/
│       ├── policy-ec2-role.json                 # menor privilégio para a Role da EC2 (conta própria)
│       └── policy-grupo-atendentes.json         # leitura dos comprovantes (conta própria)
└── docs/
    └── Desafio-4_CloudAWSPizza_Guia_Learner_Lab.pdf  # guia completo (13 passos, custos, validação, limpeza)
```

## Roteiro resumido (Console da AWS, `us-east-1`)

| Passo | O que é feito | Serviço |
|---|---|---|
| 1 | Iniciar o Lab, conferir região, saldo e chave `vockey` | Learner Lab |
| 2 | VPC `CloudAWSPizza` (2 AZs, 1 pública, 2 privadas, NAT = None, Endpoint S3) | VPC |
| 3 | Security Groups `ec2-pizza-sg` e `rds-pizza-sg` | VPC / EC2 |
| 4 | Bucket S3 privado, pastas e upload de `infra/s3/` | S3 |
| 5 | DB subnet group e RDS MySQL privado (banco `pizzaria`) | RDS |
| 6 | EC2 com `LabInstanceProfile` e IMDSv2 | EC2 |
| 7 | Nginx, página vinda do S3 e teste do RDS (`infra/ec2/`, `infra/rds/`) | EC2 / S3 / RDS |
| 8 | Lambda `NotificaNovoPedido` e invocação pela EC2 (`infra/lambda/`) | Lambda / CloudWatch Logs |
| 9 | Tópico SNS `pizza-alertas` e alarme de CPU | SNS / CloudWatch |
| 10 | Alarme de disco com CloudWatch Agent (opcional, `infra/cloudwatch/`) | CloudWatch |
| 11 | Evidências de controle de acesso (IAM) | IAM / EC2 / S3 |
| 12 | Checklist de validação | Todos |
| 13 | Limpeza e `End Lab` | Todos |

O passo a passo detalhado, a estimativa de custos (cerca de US$ 6 para uma semana de laboratório), o checklist de validação, a solução de problemas e as ideias de evolução estão em
[`docs/Desafio-4_CloudAWSPizza_Guia_Learner_Lab.pdf`](docs/Desafio-4_CloudAWSPizza_Guia_Learner_Lab.pdf).

## Segurança

- Este repositório **não** contém ID da conta, endpoint do RDS, IPs, senhas nem chaves: use os marcadores `<ID-DA-CONTA>`, `<ENDPOINT-DO-RDS>`, `NOME-DO-BUCKET` e informe a senha do banco só no prompt do `mysql`.
- As credenciais temporárias do Learner Lab (`aws_access_key_id`, `aws_secret_access_key`, `aws_session_token`) e a chave `labsuser.pem` **nunca** devem ser versionadas (o `.gitignore` da raiz bloqueia `*.pem` e `.env`).
- Na EC2 e na Lambda o acesso vem do perfil da instância e da `LabRole`, sem arquivo de credenciais.

## Créditos

Enunciado: FIAP, Aula 11 - AWS Academy e Certificações.
Atividade individual de fixação de conteúdo (não vale nota).
