-- =====================================================================
-- Arquitetura Medallion: bronze -> silver -> gold
--
-- bronze = tabelas reais com dados "sujos", como chegam da origem
-- silver = views que limpam, tipam e deduplicam o bronze
-- gold   = views com o modelo de negocio (dimensoes, fatos, agregados)
--
-- Por que silver e gold sao VIEWS e nao tabelas:
-- o conector Postgres do OpenMetadata le a definicao SQL das views e
-- monta o lineage sozinho. Se fossem tabelas materializadas via CTAS,
-- o grafo ficaria vazio ate configurar o workflow de Usage/Query Log.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;

COMMENT ON SCHEMA bronze IS 'Camada bronze: copia bruta da origem, tudo em texto, com duplicatas e sujeira preservadas';
COMMENT ON SCHEMA silver IS 'Camada silver: dados limpos, tipados e deduplicados a partir do bronze';
COMMENT ON SCHEMA gold   IS 'Camada gold: modelo dimensional e agregados prontos para consumo de negocio';

-- =====================================================================
-- BRONZE - landing bruto
-- Todas as colunas de negocio sao TEXT de proposito: e assim que dado
-- chega de CSV/CDC antes de qualquer tratamento.
-- Colunas com prefixo "_" sao metadados de ingestao.
-- =====================================================================

CREATE TABLE bronze.raw_customers (
    _ingest_id     BIGSERIAL   PRIMARY KEY,
    _ingested_at   TIMESTAMPTZ NOT NULL,
    _source_system TEXT        NOT NULL,
    _source_file   TEXT,
    customer_id    TEXT,
    first_name     TEXT,
    last_name      TEXT,
    email          TEXT,
    phone          TEXT,
    birth_date     TEXT,
    country        TEXT,
    city           TEXT,
    loyalty_tier   TEXT,
    is_active      TEXT,
    created_at     TEXT,
    _raw_payload   JSONB
);

COMMENT ON TABLE  bronze.raw_customers              IS 'Extracao bruta de clientes; contem duplicatas por reprocessamento de arquivo';
COMMENT ON COLUMN bronze.raw_customers._ingested_at IS 'Momento em que a linha foi capturada; usado para deduplicar no silver';
COMMENT ON COLUMN bronze.raw_customers.email        IS 'E-mail sem normalizacao: aparece com maiusculas e espacos sobrando';
COMMENT ON COLUMN bronze.raw_customers.is_active    IS 'Booleano nao padronizado: true/TRUE/1/Y e false/FALSE/0/N';
COMMENT ON COLUMN bronze.raw_customers._raw_payload IS 'Payload JSON original da origem, preservado para auditoria';

CREATE TABLE bronze.raw_products (
    _ingest_id     BIGSERIAL   PRIMARY KEY,
    _ingested_at   TIMESTAMPTZ NOT NULL,
    _source_system TEXT        NOT NULL,
    product_id     TEXT,
    sku            TEXT,
    name           TEXT,
    category_id    TEXT,
    price          TEXT,
    cost           TEXT,
    stock_qty      TEXT,
    is_active      TEXT
);

COMMENT ON TABLE  bronze.raw_products       IS 'Extracao bruta do catalogo de produtos';
COMMENT ON COLUMN bronze.raw_products.price IS 'Valor em texto; parte das linhas usa virgula como separador decimal';

CREATE TABLE bronze.raw_orders (
    _ingest_id       BIGSERIAL   PRIMARY KEY,
    _ingested_at     TIMESTAMPTZ NOT NULL,
    _source_system   TEXT        NOT NULL,
    order_id         TEXT,
    customer_id      TEXT,
    order_date       TEXT,
    status           TEXT,
    payment_method   TEXT,
    shipping_city    TEXT,
    shipping_country TEXT,
    discount_amount  TEXT,
    total_amount     TEXT
);

COMMENT ON TABLE  bronze.raw_orders            IS 'Extracao bruta de pedidos; status vem sem padronizacao de caixa';
COMMENT ON COLUMN bronze.raw_orders.status     IS 'Status como veio da origem: DELIVERED, delivered, Delivered...';
COMMENT ON COLUMN bronze.raw_orders.order_date IS 'Data em texto ISO; algumas linhas chegam vazias';

CREATE TABLE bronze.raw_order_items (
    _ingest_id     BIGSERIAL   PRIMARY KEY,
    _ingested_at   TIMESTAMPTZ NOT NULL,
    _source_system TEXT        NOT NULL,
    order_item_id  TEXT,
    order_id       TEXT,
    product_id     TEXT,
    quantity       TEXT,
    unit_price     TEXT
);

COMMENT ON TABLE bronze.raw_order_items IS 'Extracao bruta dos itens de pedido';

-- ---------------------------------------------------------------------
-- Carga do bronze a partir do sistema de origem (schema ecommerce),
-- injetando a sujeira tipica de uma ingestao real.
-- ---------------------------------------------------------------------

INSERT INTO bronze.raw_customers
    (_ingested_at, _source_system, _source_file, customer_id, first_name, last_name,
     email, phone, birth_date, country, city, loyalty_tier, is_active, created_at, _raw_payload)
SELECT
    now() - INTERVAL '1 hour' * (random() * 72),
    'loja_online_oltp',
    'customers_' || to_char(now() - INTERVAL '1 day', 'YYYYMMDD') || '.csv',
    c.customer_id::text,
    CASE WHEN random() < 0.12 THEN '  ' || c.first_name || ' ' ELSE c.first_name END,
    CASE WHEN random() < 0.08 THEN upper(c.last_name) ELSE c.last_name END,
    CASE
        WHEN random() < 0.15 THEN upper(c.email)
        WHEN random() < 0.30 THEN '  ' || c.email || ' '
        ELSE c.email
    END,
    COALESCE(c.phone, (ARRAY['N/A','','null'])[(random() * 2)::int + 1]),
    CASE WHEN random() < 0.97 THEN c.birth_date::text ELSE '' END,
    CASE WHEN random() < 0.20 THEN lower(trim(c.country)) ELSE trim(c.country) END,
    c.city,
    CASE WHEN random() < 0.10 THEN upper(c.loyalty_tier) ELSE c.loyalty_tier END,
    CASE
        WHEN c.is_active THEN (ARRAY['true','TRUE','1','Y'])[(random() * 3)::int + 1]
        ELSE                  (ARRAY['false','FALSE','0','N'])[(random() * 3)::int + 1]
    END,
    to_char(c.created_at, 'YYYY-MM-DD HH24:MI:SS'),
    jsonb_build_object('src', 'oltp', 'tbl', 'customers', 'pk', c.customer_id)
FROM ecommerce.customers c;

-- reprocessamento de arquivo: 400 clientes chegam de novo, mais recentes
INSERT INTO bronze.raw_customers
    (_ingested_at, _source_system, _source_file, customer_id, first_name, last_name,
     email, phone, birth_date, country, city, loyalty_tier, is_active, created_at, _raw_payload)
SELECT
    b._ingested_at + INTERVAL '6 hours',
    b._source_system,
    'customers_' || to_char(now(), 'YYYYMMDD') || '_retry.csv',
    b.customer_id, b.first_name, b.last_name, b.email, b.phone, b.birth_date,
    b.country, b.city, b.loyalty_tier, b.is_active, b.created_at, b._raw_payload
FROM bronze.raw_customers b
WHERE b._ingest_id % 13 = 0;

INSERT INTO bronze.raw_products
    (_ingested_at, _source_system, product_id, sku, name, category_id, price, cost, stock_qty, is_active)
SELECT
    now() - INTERVAL '1 hour' * (random() * 48),
    'loja_online_oltp',
    p.product_id::text,
    p.sku,
    p.name,
    p.category_id::text,
    CASE WHEN random() < 0.25
         THEN replace(p.price::text, '.', ',')   -- separador decimal errado
         ELSE p.price::text END,
    p.cost::text,
    p.stock_qty::text,
    CASE WHEN p.is_active THEN 'Y' ELSE 'N' END
FROM ecommerce.products p;

INSERT INTO bronze.raw_orders
    (_ingested_at, _source_system, order_id, customer_id, order_date, status,
     payment_method, shipping_city, shipping_country, discount_amount, total_amount)
SELECT
    now() - INTERVAL '1 hour' * (random() * 24),
    'loja_online_oltp',
    o.order_id::text,
    o.customer_id::text,
    CASE WHEN random() < 0.98 THEN to_char(o.order_date, 'YYYY-MM-DD HH24:MI:SS') ELSE '' END,
    CASE
        WHEN random() < 0.30 THEN upper(o.status)
        WHEN random() < 0.45 THEN initcap(o.status)
        ELSE o.status
    END,
    o.payment_method,
    o.shipping_city,
    trim(o.shipping_country),
    o.discount_amount::text,
    CASE WHEN random() < 0.20
         THEN replace(o.total_amount::text, '.', ',')
         ELSE o.total_amount::text END
FROM ecommerce.orders o;

INSERT INTO bronze.raw_order_items
    (_ingested_at, _source_system, order_item_id, order_id, product_id, quantity, unit_price)
SELECT
    now() - INTERVAL '1 hour' * (random() * 24),
    'loja_online_oltp',
    oi.order_item_id::text,
    oi.order_id::text,
    oi.product_id::text,
    oi.quantity::text,
    CASE WHEN random() < 0.20
         THEN replace(oi.unit_price::text, '.', ',')
         ELSE oi.unit_price::text END
FROM ecommerce.order_items oi;

CREATE INDEX idx_raw_customers_email ON bronze.raw_customers (email);
CREATE INDEX idx_raw_orders_order_id ON bronze.raw_orders (order_id);

-- =====================================================================
-- SILVER - limpo, tipado e deduplicado
--
-- O padrao repetido abaixo
--     CASE WHEN <texto> ~ '<regex>' THEN <texto>::<tipo> END
-- e um cast seguro: o Postgres nao tem TRY_CAST, entao a regex garante
-- que valores invalidos viram NULL em vez de derrubar a query inteira.
-- =====================================================================

CREATE VIEW silver.customers AS
SELECT
    d.customer_id::int                                  AS customer_id,
    initcap(trim(d.first_name))                         AS first_name,
    initcap(trim(d.last_name))                          AS last_name,
    lower(trim(d.email))                                AS email,
    NULLIF(NULLIF(trim(d.phone), 'N/A'), 'null')        AS phone,
    CASE WHEN d.birth_date ~ '^\d{4}-\d{2}-\d{2}$'
         THEN d.birth_date::date END                    AS birth_date,
    upper(trim(d.country))                              AS country,
    trim(d.city)                                        AS city,
    lower(trim(d.loyalty_tier))                         AS loyalty_tier,
    upper(trim(d.is_active)) IN ('TRUE','1','Y')        AS is_active,
    CASE WHEN d.created_at ~ '^\d{4}-\d{2}-\d{2}'
         THEN d.created_at::timestamptz END             AS created_at,
    d._ingested_at                                      AS ingested_at,
    d._source_system                                    AS source_system
FROM (
    SELECT
        rc.*,
        ROW_NUMBER() OVER (
            PARTITION BY lower(trim(rc.email))
            ORDER BY rc._ingested_at DESC, rc._ingest_id DESC
        ) AS rn
    FROM bronze.raw_customers rc
    WHERE rc.customer_id ~ '^\d+$'
      AND trim(rc.email) <> ''
) AS d
WHERE d.rn = 1;

COMMENT ON VIEW silver.customers IS 'Clientes limpos: e-mail normalizado, booleano padronizado e deduplicacao mantendo a ingestao mais recente por e-mail';

CREATE VIEW silver.products AS
SELECT
    rp.product_id::int AS product_id,
    trim(rp.sku)       AS sku,
    trim(rp.name)      AS product_name,
    rp.category_id::int AS category_id,
    CASE WHEN replace(trim(rp.price), ',', '.') ~ '^-?\d+(\.\d+)?$'
         THEN replace(trim(rp.price), ',', '.')::numeric(10,2) END AS price,
    CASE WHEN replace(trim(rp.cost), ',', '.') ~ '^-?\d+(\.\d+)?$'
         THEN replace(trim(rp.cost), ',', '.')::numeric(10,2) END  AS cost,
    CASE WHEN trim(rp.stock_qty) ~ '^-?\d+$'
         THEN trim(rp.stock_qty)::int END                          AS stock_qty,
    upper(trim(rp.is_active)) = 'Y'                                AS is_active,
    rp._ingested_at                                                AS ingested_at
FROM bronze.raw_products rp
WHERE rp.product_id ~ '^\d+$';

COMMENT ON VIEW silver.products IS 'Produtos com preco e custo convertidos para numeric, tratando virgula como separador decimal';

CREATE VIEW silver.orders AS
SELECT
    ro.order_id::int    AS order_id,
    ro.customer_id::int AS customer_id,
    CASE WHEN ro.order_date ~ '^\d{4}-\d{2}-\d{2}'
         THEN ro.order_date::timestamptz END AS order_date,
    lower(trim(ro.status))                   AS status,
    lower(trim(ro.payment_method))           AS payment_method,
    trim(ro.shipping_city)                   AS shipping_city,
    upper(trim(ro.shipping_country))         AS shipping_country,
    COALESCE(
        CASE WHEN replace(trim(ro.discount_amount), ',', '.') ~ '^-?\d+(\.\d+)?$'
             THEN replace(trim(ro.discount_amount), ',', '.')::numeric(12,2) END, 0
    ) AS discount_amount,
    CASE WHEN replace(trim(ro.total_amount), ',', '.') ~ '^-?\d+(\.\d+)?$'
         THEN replace(trim(ro.total_amount), ',', '.')::numeric(12,2) END AS total_amount,
    lower(trim(ro.status)) IN ('cancelled','refunded') AS is_reverted,
    ro._ingested_at AS ingested_at
FROM bronze.raw_orders ro
WHERE ro.order_id ~ '^\d+$'
  AND ro.customer_id ~ '^\d+$';

COMMENT ON VIEW silver.orders IS 'Pedidos tipados com status normalizado em minusculas e flag is_reverted para cancelados/estornados';

CREATE VIEW silver.order_items AS
SELECT
    roi.order_item_id::bigint AS order_item_id,
    roi.order_id::int         AS order_id,
    roi.product_id::int       AS product_id,
    trim(roi.quantity)::int   AS quantity,
    CASE WHEN replace(trim(roi.unit_price), ',', '.') ~ '^-?\d+(\.\d+)?$'
         THEN replace(trim(roi.unit_price), ',', '.')::numeric(10,2) END AS unit_price,
    trim(roi.quantity)::int *
        CASE WHEN replace(trim(roi.unit_price), ',', '.') ~ '^-?\d+(\.\d+)?$'
             THEN replace(trim(roi.unit_price), ',', '.')::numeric(10,2) END AS line_total,
    roi._ingested_at AS ingested_at
FROM bronze.raw_order_items roi
WHERE roi.order_id ~ '^\d+$'
  AND roi.product_id ~ '^\d+$'
  AND trim(roi.quantity) ~ '^\d+$';

COMMENT ON VIEW silver.order_items IS 'Itens de pedido tipados, com line_total recalculado a partir do dado limpo';

-- =====================================================================
-- GOLD - modelo de negocio
-- =====================================================================

CREATE VIEW gold.dim_customer AS
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS full_name,
    c.email,
    c.country,
    c.city,
    c.loyalty_tier,
    c.is_active,
    c.created_at                                        AS customer_since,
    date_part('year', age(c.birth_date))::int           AS age_years,
    CASE
        WHEN date_part('year', age(c.birth_date)) < 25 THEN '18-24'
        WHEN date_part('year', age(c.birth_date)) < 35 THEN '25-34'
        WHEN date_part('year', age(c.birth_date)) < 50 THEN '35-49'
        WHEN date_part('year', age(c.birth_date)) < 65 THEN '50-64'
        ELSE '65+'
    END AS age_band
FROM silver.customers c;

COMMENT ON VIEW gold.dim_customer IS 'Dimensao de cliente com faixa etaria derivada, pronta para uso em BI';

CREATE VIEW gold.dim_product AS
SELECT
    p.product_id,
    p.sku,
    p.product_name,
    cat.name        AS category_name,
    parent.name     AS parent_category_name,
    p.price,
    p.cost,
    p.price - p.cost                                          AS unit_margin,
    CASE WHEN p.price > 0
         THEN round(((p.price - p.cost) / p.price) * 100, 2) END AS margin_pct,
    p.is_active
FROM silver.products p
LEFT JOIN ecommerce.categories cat    ON cat.category_id = p.category_id
LEFT JOIN ecommerce.categories parent ON parent.category_id = cat.parent_category_id;

COMMENT ON VIEW gold.dim_product IS 'Dimensao de produto com categoria desnormalizada e margem unitaria calculada';

CREATE VIEW gold.fact_sales AS
SELECT
    oi.order_item_id,
    oi.order_id,
    o.customer_id,
    oi.product_id,
    o.order_date::date                       AS order_date,
    date_trunc('month', o.order_date)::date  AS order_month,
    o.status,
    o.payment_method,
    o.shipping_country,
    oi.quantity,
    oi.unit_price,
    oi.line_total,
    oi.quantity * p.cost                     AS line_cost,
    oi.line_total - (oi.quantity * p.cost)   AS line_margin
FROM silver.order_items oi
JOIN silver.orders   o ON o.order_id = oi.order_id
JOIN silver.products p ON p.product_id = oi.product_id
WHERE NOT o.is_reverted
  AND o.order_date IS NOT NULL;

COMMENT ON VIEW gold.fact_sales IS 'Tabela fato na granularidade de item de pedido, ja excluindo cancelados e estornados';

CREATE VIEW gold.agg_monthly_revenue AS
SELECT
    fs.order_month,
    fs.shipping_country,
    COUNT(DISTINCT fs.order_id)     AS orders_count,
    COUNT(DISTINCT fs.customer_id)  AS unique_customers,
    SUM(fs.quantity)                AS units_sold,
    ROUND(SUM(fs.line_total), 2)    AS revenue,
    ROUND(SUM(fs.line_margin), 2)   AS margin,
    ROUND(SUM(fs.line_total) / NULLIF(COUNT(DISTINCT fs.order_id), 0), 2) AS avg_ticket
FROM gold.fact_sales fs
GROUP BY fs.order_month, fs.shipping_country;

COMMENT ON VIEW gold.agg_monthly_revenue IS 'Receita e margem por mes e pais de entrega';

CREATE VIEW gold.agg_customer_360 AS
SELECT
    dc.customer_id,
    dc.full_name,
    dc.email,
    dc.country,
    dc.loyalty_tier,
    dc.age_band,
    COUNT(DISTINCT fs.order_id)                  AS lifetime_orders,
    COALESCE(ROUND(SUM(fs.line_total), 2), 0)    AS lifetime_revenue,
    COALESCE(ROUND(SUM(fs.line_margin), 2), 0)   AS lifetime_margin,
    MAX(fs.order_date)                           AS last_purchase_at,
    CURRENT_DATE - MAX(fs.order_date)            AS days_since_last_purchase,
    CASE
        WHEN MAX(fs.order_date) IS NULL                        THEN 'never_purchased'
        WHEN CURRENT_DATE - MAX(fs.order_date) <= 90           THEN 'active'
        WHEN CURRENT_DATE - MAX(fs.order_date) <= 270          THEN 'at_risk'
        ELSE 'churned'
    END AS lifecycle_stage
FROM gold.dim_customer dc
LEFT JOIN gold.fact_sales fs ON fs.customer_id = dc.customer_id
GROUP BY dc.customer_id, dc.full_name, dc.email, dc.country, dc.loyalty_tier, dc.age_band;

COMMENT ON VIEW gold.agg_customer_360 IS 'Visao 360 do cliente com receita acumulada e estagio de ciclo de vida (active, at_risk, churned)';

ANALYZE;
