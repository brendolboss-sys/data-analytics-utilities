# Data-Analytics-Utilities

Repositório pessoal de apoio ao trabalho de análise de dados. Reúne três frentes:

1. **Setup de ambiente** — guias de instalação das ferramentas que eu uso, em [`install/`](install/README.md), para não repesquisar o mesmo passo a passo a cada máquina nova ou reinstalação.
2. **Ambientes prontos** — stacks em Docker Compose que sobem com um comando, como o [OpenMetadata](openmetadata/README.md) em `openmetadata/`.
3. **Utilidades** — scripts, queries e automações reaproveitáveis do dia a dia (ainda sendo populado).

Tudo em português e escrito para consulta rápida: cada guia tem requisitos, comandos prontos para copiar, uma etapa de verificação e uma seção de erros reais com a correção.

## Stack de referência

| Camada | Ferramentas |
|---|---|
| Bancos relacionais | PostgreSQL, MySQL |
| Data warehouse | BigQuery (GCP) |
| Análise e automação | Python (pandas, Jupyter) |
| Transformação e orquestração | dbt, Airflow |
| Governança e catálogo | OpenMetadata |
| Ambiente | WSL2, Docker, Git |

## Estrutura

```
.
├── install/          # guias de instalação de ferramentas (ver índice)
├── openmetadata/     # catálogo de dados local via Docker Compose
└── README.md
```

## Guias de instalação

Índice completo, com ordem recomendada e comparação Docker Desktop vs. CLI: [`install/README.md`](install/README.md).

### Ambiente base

| Guia | Plataforma | Notas |
|---|---|---|
| [WSL2](install/wsl2-windows.md) | Windows | Pré-requisito do Docker Desktop; inclui `.wslconfig` para limitar RAM |
| [Docker Desktop](install/docker-desktop-windows.md) | Windows | Interface gráfica; **atenção ao licenciamento** acima de 250 funcionários |
| [Docker CLI](install/docker-cli-ubuntu.md) | Ubuntu / WSL2 | Repositório apt oficial; sem restrição de licença |

> Escolher **um** dos dois Dockers — os dois na mesma distro WSL disputam o mesmo socket.

### Clientes de banco

| Guia | Plataforma | Notas |
|---|---|---|
| [pgAdmin](install/pgadmin.md) | Windows / Ubuntu | Também cobre a instalação via pip e via container |
| [MySQL Workbench](install/mysql-workbench.md) | Windows / Ubuntu | Inclui conexão por túnel SSH e import/export de dumps |

### Versionamento e documentação

| Guia | Plataforma | Notas |
|---|---|---|
| [GitHub Desktop](install/github-desktop.md) | Windows / Ubuntu | No Linux é fork da comunidade, não build oficial |
| [Obsidian](install/obsidian-windows.md) | Windows | Cofre dentro de repositório Git, com `.gitignore` sugerido |

## Ambientes prontos (Docker Compose)

| Ambiente | O que é | Como subir |
|---|---|---|
| [OpenMetadata](openmetadata/README.md) | Catálogo de dados: busca de tabelas, descrição de colunas, lineage e profiler. Já vem com um Postgres de demonstração (`shop_demo`) populado para testar a ingestão | `cd openmetadata && docker compose up -d` → http://localhost:8585 |

> Precisa de ~8 GB de RAM livres e ~8 GB de disco. O README da pasta tem o passo a passo
> completo, explicado do zero, e a lista de erros comuns.

## Convenções

- Comandos com `PS>` rodam no **PowerShell do Windows**; com `$`, no **terminal Linux** (Ubuntu ou WSL2).
- Projetos e cofres ficam **dentro** do sistema de arquivos do Linux (`~/projetos`), nunca em `/mnt/c` — o acesso cruzado entre os sistemas de arquivos é ordens de magnitude mais lento.

## A fazer

Guias da stack que ainda não estão documentados:

- [ ] gcloud CLI e autenticação em BigQuery (ADC, service accounts)
- [ ] Python: pyenv/uv, ambientes virtuais e Jupyter
- [ ] dbt: instalação e `profiles.yml` para BigQuery
- [ ] Airflow local via Docker Compose
- [ ] Git: configuração de SSH, chaves e `.gitconfig` base
- [ ] Pasta de utilidades: scripts e queries recorrentes
