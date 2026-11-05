# Tech Challenge Fase 1: ToggleMaster

Projeto avaliativo da **Fase-1 (Cultura DevOps, Cloud e Arquiteturas)** do curso **FIAP-6DCLT - DevOps e Arquitetura Cloud**, feito em grupo (**Grupo 51**).

O **ToggleMaster** é uma plataforma de *feature flags* da empresa fictícia DevOps Solutions Inc. Nesta fase, o MVP monolítico [toggle-master-monolith](https://github.com/dougls/toggle-master-monolith) (API REST em Python/Flask com PostgreSQL) foi executado localmente e depois publicado manualmente na AWS: EC2 na sub-rede pública e RDS PostgreSQL na sub-rede privada.

## Entregáveis

| Entregável | Link |
|---|---|
| Vídeo de demonstração | [YouTube](https://www.youtube.com/watch?v=xE9p_n9Ksns) |
| Relatório de entrega revisado (participantes, análise do monolito, 12 fatores, arquitetura, custos, deploy) | [docs/ENTREGA.pdf](docs/ENTREGA.pdf) |
| Diagrama de arquitetura | [imagem](docs/Diagrama.png) · [editável no diagrams.net](<https://app.diagrams.net/#Uhttps%3A%2F%2Fraw.githubusercontent.com%2Flucianoscs%2FFIAP-6DCLT-DevOps-e-Arquitetura-Cloud%2Fmain%2FFase-1%2520(Cultura%2520DevOps%252C%2520Cloud%2520e%2520Arquiteturas)%2FTechChallenge%2FTechChallenge-ToggleMaster%2Fdocs%2Farquitetura-aws-togglemaster.drawio>) · [baixar .drawio](docs/arquitetura-aws-togglemaster.drawio?raw=true) |
| Estimativa de custos (AWS Pricing Calculator): **US$ 26,82/mês** | [calculadora](https://calculator.aws/#/estimate?id=da581e087bc91962f325f39ba79873f046ad0e2d) · [export em PDF](docs/AWScalculator.pdf) · relatório, seção 3.5 |
| Repositório original do grupo | [LucasTrombiniBatista/ToggleMaster-Tech-Challenge](https://github.com/LucasTrombiniBatista/ToggleMaster-Tech-Challenge) |
| Lab de execução local (Vagrant + Docker Compose) | [lab-local/](lab-local/) |

![Arquitetura AWS do ToggleMaster](docs/Diagrama.png)

## Requisitos do enunciado × entrega

| Requisito | Onde está | Situação |
|---|---|---|
| Executar o monolito localmente | Relatório 2.2 e [lab-local](lab-local/) | ✅ |
| Por que é um monolito; vantagens e desvantagens para um MVP | Relatório 2.3 e 2.4 | ✅ |
| 12-Factor App: o que atende e o que ajustar | Relatório 2.5 (4 fatores atendidos, 8 parciais) | ✅ |
| Diagrama: VPC com sub-redes pública e privada, EC2 pública, RDS privado | Relatório 3.1 e diagrama | ✅ |
| SG da EC2 com HTTP/HTTPS e SSH de um IP específico | Relatório 3.3 | ✅ SSH restrito; HTTP servido na 5000; 80/443 com Nginx documentados como ajuste |
| SG do RDS aceitando só o SG da EC2 | Relatório 3.3 | ✅ |
| Estimativa de custo mensal | Relatório 3.5 | ✅ revisada (com EBS e IPv4) |
| Provisionar no console, SSH, instalar, configurar o RDS por variáveis de ambiente e validar o acesso público | Relatório 3.6 e vídeo | ✅ |
| Vídeo de até 15 min; relatório com participantes, links, desafios e print de custos | Vídeo e relatório | ✅ |

## Revisão aplicada (novembro de 2026)

O relatório revisado mantém a análise, a arquitetura e o deploy entregues em 27/10/2026. As mudanças estão listadas na seção 3.9 do PDF e destacadas em azul nas tabelas:

1. **Custos (3.5):** a estimativa original (US$ 21,57) não incluía o disco da EC2 nem o IPv4 público, que a AWS cobra desde fevereiro de 2024. Os dois itens foram acrescentados na própria calculadora, com novo link, novo export e novo print no relatório. O custo passa a **US$ 26,82/mês**:

   | Serviço na calculadora | Configuração | US$/mês |
   |---|---|---|
   | Amazon EC2 | t3.micro (7,59) + EBS gp3 20 GB (1,60) | 9,19 |
   | Amazon RDS for PostgreSQL | db.t4g.micro, Single-AZ, 20 GB gp2 | 13,98 |
   | Amazon VPC | 1 IPv4 público em uso | 3,65 |
   | **Total** (12 meses: US$ 321,84) | | **26,82** |

2. **HTTP/HTTPS (3.3):** o parágrafo sobre HTTPS foi reescrito. As regras 80/443 com Nginx como proxy reverso foram registradas como ajuste recomendado para cumprir o requisito, já que a entrega serviu HTTP direto na porta 5000.
3. **Deploy (3.6):** a URL do repositório foi explicitada no `git clone`, e um novo passo 6 (systemd + `EnvironmentFile` com permissão 600) mantém a aplicação no ar depois que a sessão SSH é encerrada.
4. **Diagrama:** a imagem avulsa passou a ser a mesma figura do relatório, que já trazia a nota sobre a 2ª sub-rede privada (10.0.3.0/24, us-east-2b). Também foi acrescentado um diagrama editável com as duas sub-redes privadas desenhadas. O link do relatório original para o diagrams.net foi mantido.
5. **Redação:** ajustes pontuais.

## Participantes (Grupo 51)

Chrystian Pinheiro Farias, Lucas Trombini Batista dos Santos, Luciano Silva, Luiz Guilherme Nunes Fernandes e Pedro Lucas Marinho Soares Souza.

Os IPs que aparecem no relatório e no diagrama (198.51.100.10, 203.0.113.10) são endereços de exemplo, das faixas reservadas para documentação. Nenhuma credencial está versionada.
