-- =====================================================================
-- Banco de demonstração para o OpenMetadata
-- Schema OLTP de uma loja online + camada analítica derivada.
--
-- Escolhas propositais para exercitar o catálogo:
--   * 2 schemas          -> hierarquia database > schema > table na UI
--   * FKs (inclusive     -> aba "Relationships" / constraints
--     auto-referência)
--   * COMMENTs           -> descrições vindas da fonte, sem digitar nada
--   * tipos variados     -> jsonb, uuid, text[], numeric, timestamptz
--     (bom para o profiler)
--   * colunas anuláveis  -> o profiler mostra % de nulos diferente de zero
--   * generated column   -> line_total é calculada pelo banco
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

CREATE SCHEMA IF NOT EXISTS ecommerce;
CREATE SCHEMA IF NOT EXISTS analytics;

COMMENT ON SCHEMA ecommerce IS 'Dados transacionais da loja online (OLTP)';
COMMENT ON SCHEMA analytics IS 'Camada analitica derivada do schema ecommerce';

-- ---------------------------------------------------------------------
-- categories (auto-referenciada: categoria pai -> subcategoria)
-- ---------------------------------------------------------------------
CREATE TABLE ecommerce.categories (
    category_id        SERIAL       PRIMARY KEY,
    name               VARCHAR(80)  NOT NULL UNIQUE,
    parent_category_id INTEGER      REFERENCES ecommerce.categories(category_id),
    description        TEXT,
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now()
);

COMMENT ON TABLE  ecommerce.categories                    IS 'Arvore de categorias de produtos';
COMMENT ON COLUMN ecommerce.categories.parent_category_id IS 'Auto-referencia para a categoria pai; NULL indica categoria raiz';
COMMENT ON COLUMN ecommerce.categories.name               IS 'Nome unico da categoria';

-- ---------------------------------------------------------------------
-- customers
-- ---------------------------------------------------------------------
CREATE TABLE ecommerce.customers (
    customer_id  SERIAL       PRIMARY KEY,
    first_name   VARCHAR(60)  NOT NULL,
    last_name    VARCHAR(60)  NOT NULL,
    email        VARCHAR(160) NOT NULL UNIQUE,
    phone        VARCHAR(24),
    birth_date   DATE,
    country      CHAR(2)      NOT NULL,
    city         VARCHAR(80),
    loyalty_tier VARCHAR(10)  NOT NULL DEFAULT 'bronze',
    is_active    BOOLEAN      NOT NULL DEFAULT true,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT chk_loyalty_tier CHECK (loyalty_tier IN ('bronze','silver','gold','platinum'))
);

COMMENT ON TABLE  ecommerce.customers              IS 'Cadastro de clientes da loja';
COMMENT ON COLUMN ecommerce.customers.email        IS 'E-mail de login, unico por cliente (dado pessoal - candidato a tag PII)';
COMMENT ON COLUMN ecommerce.customers.phone        IS 'Telefone de contato; opcional (dado pessoal - candidato a tag PII)';
COMMENT ON COLUMN ecommerce.customers.birth_date   IS 'Data de nascimento (dado pessoal - candidato a tag PII)';
COMMENT ON COLUMN ecommerce.customers.country      IS 'Codigo ISO 3166-1 alfa-2 do pais';
COMMENT ON COLUMN ecommerce.customers.loyalty_tier IS 'Faixa do programa de fidelidade: bronze, silver, gold ou platinum';

CREATE INDEX idx_customers_country ON ecommerce.customers (country);
CREATE INDEX idx_customers_tier    ON ecommerce.customers (loyalty_tier);

-- ---------------------------------------------------------------------
-- products
-- ---------------------------------------------------------------------
CREATE TABLE ecommerce.products (
    product_id  SERIAL        PRIMARY KEY,
    sku         VARCHAR(20)   NOT NULL UNIQUE,
    name        VARCHAR(140)  NOT NULL,
    description TEXT,
    category_id INTEGER       NOT NULL REFERENCES ecommerce.categories(category_id),
    price       NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    cost        NUMERIC(10,2) CHECK (cost >= 0),
    weight_kg   NUMERIC(7,3),
    stock_qty   INTEGER       NOT NULL DEFAULT 0,
    tags        TEXT[],
    attributes  JSONB,
    is_active   BOOLEAN       NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT now()
);

COMMENT ON TABLE  ecommerce.products            IS 'Catalogo de produtos disponiveis para venda';
COMMENT ON COLUMN ecommerce.products.sku        IS 'Codigo interno unico do produto (stock keeping unit)';
COMMENT ON COLUMN ecommerce.products.price      IS 'Preco de venda ao cliente em BRL';
COMMENT ON COLUMN ecommerce.products.cost       IS 'Custo de aquisicao em BRL; usado para calcular margem';
COMMENT ON COLUMN ecommerce.products.tags       IS 'Lista de etiquetas livres para busca';
COMMENT ON COLUMN ecommerce.products.attributes IS 'Atributos variaveis por produto em JSON (cor, tamanho, voltagem...)';

CREATE INDEX idx_products_category ON ecommerce.products (category_id);
CREATE INDEX idx_products_active   ON ecommerce.products (is_active);

-- ---------------------------------------------------------------------
-- orders
-- ---------------------------------------------------------------------
CREATE TABLE ecommerce.orders (
    order_id         SERIAL        PRIMARY KEY,
    customer_id      INTEGER       NOT NULL REFERENCES ecommerce.customers(customer_id),
    order_date       TIMESTAMPTZ   NOT NULL,
    status           VARCHAR(20)   NOT NULL,
    payment_method   VARCHAR(20),
    shipping_city    VARCHAR(80),
    shipping_country CHAR(2),
    discount_amount  NUMERIC(10,2) NOT NULL DEFAULT 0,
    total_amount     NUMERIC(12,2) NOT NULL DEFAULT 0,
    CONSTRAINT chk_order_status CHECK (status IN ('pending','paid','shipped','delivered','cancelled','refunded'))
);

COMMENT ON TABLE  ecommerce.orders                 IS 'Pedidos realizados pelos clientes';
COMMENT ON COLUMN ecommerce.orders.status          IS 'Situacao do pedido: pending, paid, shipped, delivered, cancelled ou refunded';
COMMENT ON COLUMN ecommerce.orders.total_amount    IS 'Valor final do pedido ja com desconto aplicado';
COMMENT ON COLUMN ecommerce.orders.discount_amount IS 'Desconto concedido em BRL';

CREATE INDEX idx_orders_customer ON ecommerce.orders (customer_id);
CREATE INDEX idx_orders_date     ON ecommerce.orders (order_date);
CREATE INDEX idx_orders_status   ON ecommerce.orders (status);

-- ---------------------------------------------------------------------
-- order_items  (line_total e calculada pelo proprio Postgres)
-- ---------------------------------------------------------------------
CREATE TABLE ecommerce.order_items (
    order_item_id BIGSERIAL     PRIMARY KEY,
    order_id      INTEGER       NOT NULL REFERENCES ecommerce.orders(order_id) ON DELETE CASCADE,
    product_id    INTEGER       NOT NULL REFERENCES ecommerce.products(product_id),
    quantity      INTEGER       NOT NULL CHECK (quantity > 0),
    unit_price    NUMERIC(10,2) NOT NULL,
    line_total    NUMERIC(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED
);

COMMENT ON TABLE  ecommerce.order_items            IS 'Itens que compoem cada pedido';
COMMENT ON COLUMN ecommerce.order_items.unit_price IS 'Preco unitario congelado no momento da compra';
COMMENT ON COLUMN ecommerce.order_items.line_total IS 'Coluna gerada pelo banco: quantity * unit_price';

CREATE INDEX idx_order_items_order   ON ecommerce.order_items (order_id);
CREATE INDEX idx_order_items_product ON ecommerce.order_items (product_id);

-- ---------------------------------------------------------------------
-- payments
-- ---------------------------------------------------------------------
CREATE TABLE ecommerce.payments (
    payment_id      BIGSERIAL     PRIMARY KEY,
    order_id        INTEGER       NOT NULL UNIQUE REFERENCES ecommerce.orders(order_id) ON DELETE CASCADE,
    amount          NUMERIC(12,2) NOT NULL,
    method          VARCHAR(20)   NOT NULL,
    status          VARCHAR(20)   NOT NULL,
    transaction_ref UUID          NOT NULL DEFAULT gen_random_uuid(),
    paid_at         TIMESTAMPTZ
);

COMMENT ON TABLE  ecommerce.payments                 IS 'Pagamentos conciliados por pedido (um pagamento por pedido)';
COMMENT ON COLUMN ecommerce.payments.transaction_ref IS 'Identificador da transacao no gateway de pagamento';
COMMENT ON COLUMN ecommerce.payments.paid_at         IS 'Momento da confirmacao; NULL enquanto o pagamento nao foi aprovado';
