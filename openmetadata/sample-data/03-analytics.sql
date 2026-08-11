-- =====================================================================
-- Camada analitica.
-- As views existem para o OpenMetadata parsear o SQL e desenhar lineage
-- automatico ate as tabelas de ecommerce (View Lineage workflow).
-- =====================================================================

-- ---------------------------------------------------------------------
-- Pedidos agregados por cliente
-- ---------------------------------------------------------------------
CREATE VIEW analytics.v_customer_orders AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.country,
    c.loyalty_tier,
    COUNT(o.order_id)                                     AS total_orders,
    COALESCE(SUM(o.total_amount), 0)                      AS total_spent,
    COALESCE(ROUND(AVG(o.total_amount), 2), 0)            AS avg_order_value,
    MIN(o.order_date)                                     AS first_order_at,
    MAX(o.order_date)                                     AS last_order_at
FROM ecommerce.customers c
LEFT JOIN ecommerce.orders o
       ON o.customer_id = c.customer_id
      AND o.status NOT IN ('cancelled', 'refunded')
GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.country, c.loyalty_tier;

COMMENT ON VIEW analytics.v_customer_orders IS 'Resumo de pedidos por cliente, ignorando cancelados e estornados';

-- ---------------------------------------------------------------------
-- Receita e margem por produto
-- ---------------------------------------------------------------------
CREATE VIEW analytics.v_product_revenue AS
SELECT
    p.product_id,
    p.sku,
    p.name                                        AS product_name,
    cat.name                                      AS category_name,
    parent.name                                   AS parent_category_name,
    p.price,
    p.cost,
    COALESCE(SUM(oi.quantity), 0)                 AS units_sold,
    COALESCE(SUM(oi.line_total), 0)               AS gross_revenue,
    COALESCE(SUM(oi.quantity * p.cost), 0)        AS total_cost,
    COALESCE(SUM(oi.line_total) - SUM(oi.quantity * p.cost), 0) AS gross_margin
FROM ecommerce.products p
JOIN ecommerce.categories cat        ON cat.category_id = p.category_id
LEFT JOIN ecommerce.categories parent ON parent.category_id = cat.parent_category_id
LEFT JOIN ecommerce.order_items oi    ON oi.product_id = p.product_id
LEFT JOIN ecommerce.orders o          ON o.order_id = oi.order_id
                                     AND o.status NOT IN ('cancelled', 'refunded')
GROUP BY p.product_id, p.sku, p.name, cat.name, parent.name, p.price, p.cost;

COMMENT ON VIEW analytics.v_product_revenue IS 'Receita, custo e margem bruta acumulados por produto';

-- ---------------------------------------------------------------------
-- Vendas por mes
-- ---------------------------------------------------------------------
CREATE VIEW analytics.v_monthly_sales AS
SELECT
    date_trunc('month', o.order_date)::date AS sales_month,
    o.status,
    COUNT(DISTINCT o.order_id)              AS orders_count,
    COUNT(DISTINCT o.customer_id)           AS unique_customers,
    SUM(o.total_amount)                     AS revenue,
    ROUND(AVG(o.total_amount), 2)           AS avg_ticket
FROM ecommerce.orders o
GROUP BY date_trunc('month', o.order_date), o.status;

COMMENT ON VIEW analytics.v_monthly_sales IS 'Serie mensal de pedidos e receita, quebrada por status';

-- ---------------------------------------------------------------------
-- Tabela derivada (nao e view): simula um job de ETL ja materializado
-- ---------------------------------------------------------------------
-- Segmentacao por quartil de gasto em vez de limites fixos em reais:
-- limites fixos jogariam quase todo mundo num unico balde quando o volume
-- de pedidos muda, e a coluna perderia utilidade como dimensao de teste.
CREATE TABLE analytics.customer_lifetime_value AS
SELECT
    t.customer_id,
    t.loyalty_tier,
    t.country,
    t.total_orders,
    t.total_spent,
    t.avg_order_value,
    CASE
        WHEN t.total_spent = 0 THEN 'inactive'
        WHEN t.spend_quartile = 4 THEN 'high'
        WHEN t.spend_quartile = 3 THEN 'medium'
        ELSE 'low'
    END AS value_segment,
    now() AS computed_at
FROM (
    SELECT
        vco.*,
        ntile(4) OVER (ORDER BY vco.total_spent) AS spend_quartile
    FROM analytics.v_customer_orders vco
) AS t;

ALTER TABLE analytics.customer_lifetime_value
    ADD PRIMARY KEY (customer_id);

COMMENT ON TABLE  analytics.customer_lifetime_value               IS 'Snapshot materializado do valor do cliente; alimentado a partir de analytics.v_customer_orders';
COMMENT ON COLUMN analytics.customer_lifetime_value.value_segment IS 'Segmento por gasto acumulado: high, medium, low ou inactive';
COMMENT ON COLUMN analytics.customer_lifetime_value.computed_at   IS 'Momento em que o snapshot foi calculado';

ANALYZE;
