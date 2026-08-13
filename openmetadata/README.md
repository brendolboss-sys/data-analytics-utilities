# OpenMetadata local (Docker Compose)

Setup local do [OpenMetadata](https://open-metadata.org/) **1.13.3** usando PostgreSQL,
com um banco de demonstração já populado para você testar tudo sem precisar de acesso
a nenhum dado real.

## O que é OpenMetadata?

É um **catálogo de dados**: um site interno onde ficam registradas todas as tabelas,
views e pipelines da empresa, com a explicação do que cada coisa significa.

A analogia mais direta é a de uma **biblioteca**. Os dados são os livros, espalhados em
vários bancos e planilhas. O OpenMetadata é o *fichário* da biblioteca — ele não guarda
os livros, guarda a informação sobre eles: onde estão, do que tratam, quem é o
responsável, quando foram atualizados pela última vez.

Ele resolve perguntas que todo mundo que trabalha com dados faz toda semana:

| Pergunta | O que o OpenMetadata mostra |
|---|---|
| "Que tabela tem a receita por cliente?" | Busca por texto em todas as tabelas de todos os bancos conectados |
| "O que significa a coluna `status`?" | Descrição da coluna, escrita por quem entende do assunto |
| "Se eu mudar essa tabela, o que quebra?" | **Lineage**: o grafo de quem alimenta quem |
| "Esses dados estão confiáveis?" | **Profiler**: % de nulos, valores distintos, mínimo/máximo por coluna |
| "Quem é o dono disso?" | Owner, time responsável, tags de PII/confidencialidade |

Importante: o OpenMetadata **não copia seus dados**. Ele se conecta nos bancos, lê só a
estrutura (nomes de tabelas, colunas, tipos, comentários) e algumas estatísticas — esse
processo de leitura é chamado de **ingestão**.

### Vocabulário mínimo

- **Metadado** — informação *sobre* o dado. `cpf` é dado; "coluna `cpf`, tipo texto, contém PII" é metadado.
- **Service** — uma conexão para uma fonte de dados (um banco, um data warehouse, um BI).
- **Ingestão** — o robô que varre a fonte e traz os metadados para o catálogo.
- **Lineage** — o desenho de origem e destino: a tabela A alimenta a view B, que alimenta o relatório C.
- **Profiler** — estatísticas por coluna, para você avaliar a qualidade dos dados.

## O que sobe nesta pasta

O `docker compose` liga 6 containers de uma vez. Você não precisa entender cada um para
usar, mas ajuda saber que **não é uma aplicação só**:

```
                 você, no navegador
                        |
                 http://localhost:8585
                        |
              [ openmetadata-server ]   <- a aplicação e a tela
                    /        \
        [ postgresql ]    [ elasticsearch ]
        guarda o catálogo   faz a busca funcionar
                        |
              [ ingestion / Airflow ]   <- o robô que lê as fontes
                        |
              [ sample-postgres ]       <- banco fake, a "fonte de dados"
```

| Serviço | Container | Porta host | Para que serve |
|---|---|---|---|
| `openmetadata-server` | `openmetadata_server` | **8585** (UI/API), 8586 (admin/health) | Aplicação principal |
| `postgresql` | `openmetadata_postgresql` | 5432 | Metastore (OpenMetadata + Airflow) |
| `elasticsearch` | `openmetadata_elasticsearch` | 9200, 9300 | Índice de busca |
| `ingestion` | `openmetadata_ingestion` | 8080 | Airflow (conectores de ingestão) |
| `execute-migrate-all` | `execute_migrate_all` | — | Job one-shot de migração do schema |
| `sample-postgres` | `openmetadata_sample_postgres` | 5433 | Banco de demonstração (fonte fake) |

> A variante PostgreSQL foi escolhida porque a porta **3306 já está ocupada** nesta máquina
> por outro MySQL, o que quebraria a variante padrão do OpenMetadata.

## Antes de começar

| Requisito | Detalhe |
|---|---|
| Docker + Compose v2 | `docker compose version` tem que responder. Se não tiver, veja os guias de [Docker Desktop](../install/docker-desktop-windows.md) ou [Docker CLI](../install/docker-cli-ubuntu.md) |
| RAM | **8 GB livres** para o Docker. É um stack pesado: Java + Elasticsearch + Airflow |
| Disco | **~8 GB** de imagens. A imagem de ingestão sozinha tem 5 GB |
| Internet | Só na primeira vez, para baixar as imagens (pode levar 10–30 min) |
| Portas livres | 8585, 8586, 8080, 5432, 5433, 9200, 9300 |

No Windows, rode tudo **dentro do WSL2**, com esta pasta no sistema de arquivos do Linux
(`~/projetos/...`) — nunca em `/mnt/c`, onde o Docker fica ordens de magnitude mais lento.

## Passo a passo — primeira execução

**1. Abra o terminal nesta pasta**

```bash
cd caminho/do/repositorio/openmetadata
```

**2. Confirme que o Docker está de pé**

```bash
docker compose version   # tem que imprimir uma versão v2.x ou superior
docker ps                # tem que listar (mesmo que vazio), sem erro de permissão
```

Se aparecer `permission denied` no socket, seu usuário não está no grupo `docker` —
veja o [guia do Docker CLI](../install/docker-cli-ubuntu.md).

**3. Suba o stack**

```bash
docker compose up -d
```

O `-d` significa *detached*: os containers ficam rodando em segundo plano e o terminal
volta a ficar livre. Nesta primeira vez o comando vai baixar ~8 GB de imagens; é normal
demorar. Se a rede cair no meio, rode o mesmo comando de novo — ele continua de onde parou.

**4. Acompanhe a inicialização**

```bash
docker compose logs -f openmetadata-server
```

Espere aparecer algo como `Started @...ms` / `Server started`. Leva **2 a 3 minutos**
depois do download. Saia do acompanhamento com `Ctrl+C` — isso fecha só o log, **não**
derruba os containers.

Nesse meio tempo é normal ver o servidor reclamar e reiniciar: ele espera o
`execute-migrate-all` (que cria as tabelas do catálogo) terminar antes.

**5. Abra a interface**

http://localhost:8585

| Campo | Valor |
|---|---|
| E-mail | `admin@open-metadata.org` |
| Senha | `admin` |

O Airflow, se precisar olhar as execuções de ingestão, fica em http://localhost:8080
com `admin` / `admin`.

### Como saber se funcionou

```bash
docker compose ps
```

Todos os serviços devem estar `running` (o `execute_migrate_all` aparece como `exited (0)`
— isso é o esperado, é um job que roda uma vez e termina). E:

```bash
curl -s http://localhost:8586/healthcheck
```

Deve responder um JSON com `"healthy":true`.

## Comandos do dia a dia

```bash
# subir tudo
docker compose up -d

# ver o que está rodando
docker compose ps

# ver logs de um serviço
docker compose logs -f openmetadata-server

# parar (mantém containers e dados)
docker compose stop

# voltar depois de um stop
docker compose start

# parar e remover os containers (mantém os dados)
docker compose down

# APAGAR TUDO, inclusive os dados
docker compose down -v && rm -rf ./docker-volume
```

> Lembre de dar `docker compose stop` quando não estiver usando: o stack consome vários
> GB de RAM parado.

## Primeiro roteiro dentro da interface

Com o stack no ar, o caminho mais curto para ver o OpenMetadata fazendo o que ele faz de
melhor é catalogar o banco de demonstração que já sobe junto:

1. **Settings → Services → Databases → Add New Service → Postgres**
2. Preencha a conexão com os dados da tabela abaixo e clique em **Test Connection → Save**
3. **Add Ingestion** e rode nesta ordem: *Metadata* → *Profiler* → *Lineage*
4. Busque por `fact_sales` e abra a aba **Lineage**

| Campo | Valor |
|---|---|
| Username | `om_reader` |
| Password | `om_reader_pwd` |
| Host and Port | `sample-postgres:5432` |
| Database | `shop_demo` |

> **Atenção:** use `sample-postgres:5432`, **não** `localhost:5433`. Quem conecta
> é o container de ingestão, que enxerga o banco pelo nome do serviço na rede
> Docker. `localhost` ali apontaria para o próprio container de ingestão.

## Banco de demonstração (`shop_demo`)

Um PostgreSQL **separado**, com dados fake, para você catalogar e testar a
ingestão. Não faz parte do OpenMetadata — é a "fonte de dados".

| | |
|---|---|
| Container | `openmetadata_sample_postgres` |
| Porta host | **5433** (`psql -h localhost -p 5433 -U sample_admin -d shop_demo`) |
| Host interno | `sample-postgres:5432` |
| Admin | `sample_admin` / `sample_password` |
| Leitura (use este no OpenMetadata) | `om_reader` / `om_reader_pwd` |

### Conteúdo

Schema `ecommerce` (OLTP):

| Tabela | Linhas | Destaque |
|---|---:|---|
| `categories` | 14 | FK auto-referenciada (categoria pai) |
| `customers` | 5.000 | colunas PII, ~12% de telefones nulos |
| `products` | 500 | `jsonb`, `text[]`, ~20% sem descrição |
| `orders` | 20.000 | 18 meses de histórico, 6 status |
| `order_items` | 42.449 | `line_total` é coluna gerada pelo banco |
| `payments` | 17.582 | `uuid`, 1:1 com pedido |

Schema `analytics` (derivado — serve para testar lineage):

- `v_customer_orders`, `v_product_revenue`, `v_monthly_sales` — views
- `customer_lifetime_value` — tabela materializada a partir de `v_customer_orders`

O schema tem `COMMENT` em tabelas e colunas, então as descrições já chegam
preenchidas no catálogo sem você digitar nada.

### Camadas medallion (bronze → silver → gold)

Três schemas extras montando um pipeline completo, para ver lineage multi-nível:

```
ecommerce (origem OLTP)
      |
      v
bronze.raw_*        4 tabelas  - cópia bruta, tudo TEXT, com sujeira
      |
      v
silver.*            4 views    - limpo, tipado, deduplicado
      |
      v
gold.dim_* fact_* agg_*   5 views  - modelo dimensional e agregados
```

| Camada | Objetos | Linhas |
|---|---|---:|
| `bronze` | `raw_customers`, `raw_products`, `raw_orders`, `raw_order_items` | 5.384 / 500 / 20.000 / 42.444 |
| `silver` | `customers`, `products`, `orders`, `order_items` | 5.000 / 500 / 20.000 / 42.444 |
| `gold` | `dim_customer`, `dim_product`, `fact_sales`, `agg_monthly_revenue`, `agg_customer_360` | 5.000 / 500 / 38.721 / 76 / 5.000 |

**A sujeira é proposital** no bronze, para a limpeza do silver ter o que fazer:

| Problema no bronze | Ocorrências | Como o silver resolve |
|---|---:|---|
| E-mail com maiúsculas/espaços | 2.246 | `lower(trim(...))` |
| Status sem padrão de caixa | 12.161 | `lower(trim(...))` |
| Preço com vírgula decimal | 141 | `replace(',', '.')` + cast guardado por regex |
| Cliente duplicado (reprocesso) | 384 | `ROW_NUMBER()` mantendo a ingestão mais recente |
| Booleano como `true/TRUE/1/Y` | todas | normalizado para `boolean` |
| Telefone como `N/A`/`null`/vazio | ~12% | vira `NULL` de verdade |

> **Por que silver e gold são views e não tabelas:** o conector Postgres do
> OpenMetadata lê a definição SQL das views e monta o lineage sozinho. Se fossem
> tabelas materializadas via CTAS, o grafo ficaria vazio até você configurar o
> workflow de Usage/Query Log ou ligar as pontas na mão. Bronze são tabelas reais.

Para ver o grafo: rode a ingestão de *Metadata*, depois a de *Lineage*, e abra
`gold.fact_sales` → aba **Lineage**. Ele deve subir até `bronze.raw_orders`.

### Recarregar os dados do zero

Os scripts em `./sample-data` só rodam quando o volume está vazio:

```bash
docker compose rm -sf sample-postgres
docker volume rm openmetadata_sample-db-data
docker compose up -d sample-postgres
```

## Dados persistidos

- PostgreSQL: `./docker-volume/db-data-postgres` (bind mount neste diretório)
- Elasticsearch: volume nomeado `openmetadata_es-data`
- DAGs do Airflow: volumes nomeados `openmetadata_ingestion-volume-*`

## Configuração

Ajustes ficam no `.env`. As variáveis mais úteis:

- `SERVER_PORT` / `SERVER_ADMIN_PORT` — portas do servidor
- `OPENMETADATA_HEAP_OPTS` — heap da JVM (default `-Xmx1G -Xms1G`)
- `AUTHENTICATION_PROVIDER` — `basic` (login local). Para SSO, veja a
  [doc de segurança](https://docs.open-metadata.org/deployment/security)
- `LOG_LEVEL` — `INFO` / `DEBUG`

O `docker-compose.yml` é o arquivo oficial da release 1.13.3 (apenas a chave
`version:`, obsoleta no Compose v5, foi removida) mais o serviço `sample-postgres`.
Todos os valores têm default embutido, então o `.env` só serve para sobrescrever o
que você quiser.

## Troubleshooting

**A página em `localhost:8585` não abre.** Quase sempre é pressa: o servidor demora 2–3
min depois do download. Confirme com `docker compose ps` e
`docker compose logs openmetadata-server`.

**Elasticsearch não sobe:** verifique `sysctl vm.max_map_count` (precisa ser ≥ 262144).
Para corrigir na sessão atual: `sudo sysctl -w vm.max_map_count=262144`.

**Server reinicia em loop:** confira se o `execute-migrate-all` terminou com sucesso —
`docker compose logs execute-migrate-all`.

**Porta em uso** (`bind: address already in use`): ajuste o mapeamento no
`docker-compose.yml` ou `SERVER_PORT` no `.env`.

**Container morre com código 137:** é falta de memória. Aumente a RAM disponível para o
Docker (no Windows, via `.wslconfig` — veja o [guia do WSL2](../install/wsl2-windows.md)).

**Test Connection falha na UI:** revise se usou `sample-postgres:5432` como host, e não
`localhost`.
