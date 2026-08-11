-- =====================================================================
-- Geracao dos dados fake.
-- setseed deixa a geracao reproduzivel: recriar o volume produz os
-- mesmos numeros, entao os testes de profiler nao mudam a cada rebuild.
-- =====================================================================

SELECT setseed(0.42);

-- ---------------------------------------------------------------------
-- categories: 6 raizes + 8 subcategorias
-- ---------------------------------------------------------------------
INSERT INTO ecommerce.categories (name, parent_category_id, description) VALUES
    ('Eletronicos',    NULL, 'Aparelhos eletronicos em geral'),
    ('Vestuario',      NULL, 'Roupas, calcados e acessorios'),
    ('Casa e Cozinha', NULL, 'Utilidades domesticas e decoracao'),
    ('Livros',         NULL, 'Livros fisicos e digitais'),
    ('Esporte',        NULL, 'Artigos esportivos e fitness'),
    ('Beleza',         NULL, 'Cosmeticos e cuidados pessoais');

INSERT INTO ecommerce.categories (name, parent_category_id, description)
SELECT v.name, c.category_id, v.description
FROM (VALUES
    ('Smartphones',     'Eletronicos',    'Telefones celulares e acessorios'),
    ('Notebooks',       'Eletronicos',    'Computadores portateis'),
    ('Audio',           'Eletronicos',    'Fones, caixas de som e headsets'),
    ('Camisetas',       'Vestuario',      'Camisetas masculinas e femininas'),
    ('Calcados',        'Vestuario',      'Tenis, sapatos e sandalias'),
    ('Panelas',         'Casa e Cozinha', 'Panelas e utensilios de cozinha'),
    ('Suplementos',     'Esporte',        'Suplementacao esportiva'),
    ('Skincare',        'Beleza',         'Cuidados com a pele')
) AS v(name, parent_name, description)
JOIN ecommerce.categories c ON c.name = v.parent_name;

-- ---------------------------------------------------------------------
-- customers: 5.000 linhas
--   ~12% sem telefone e ~8% sem cidade -> profiler mostra nulos reais
-- ---------------------------------------------------------------------
-- Todos os sorteios ficam num subquery com "OFFSET 0" (barreira de
-- otimizacao). Sem ela o Postgres avalia o random() uma unica vez e
-- repete o mesmo valor nas 5.000 linhas -- foi o que aconteceu na
-- primeira versao, que gerou a base inteira com um unico nome e pais.
INSERT INTO ecommerce.customers
    (first_name, last_name, email, phone, birth_date, country, city, loyalty_tier, is_active, created_at)
SELECT
    s.fn,
    s.ln,
    lower(s.fn) || '.' || lower(s.ln) || s.g || '@' || s.domain,
    CASE WHEN s.r_phone < 0.88
         THEN '+55 ' || s.ddd::text || ' 9' || lpad(s.phone_num::text, 8, '0')
    END,
    DATE '1955-01-01' + s.birth_offset,
    s.ct,
    CASE WHEN s.r_city < 0.92 THEN s.city END,
    CASE
        WHEN s.r_tier < 0.55 THEN 'bronze'
        WHEN s.r_tier < 0.82 THEN 'silver'
        WHEN s.r_tier < 0.96 THEN 'gold'
        ELSE 'platinum'
    END,
    s.r_active < 0.91,
    now() - INTERVAL '1 day' * s.days_ago
FROM (
    SELECT
        g,
        (ARRAY['Ana','Bruno','Carla','Diego','Eduarda','Felipe','Gabriela','Henrique',
               'Isabela','Joao','Karina','Lucas','Mariana','Nathan','Olivia','Paulo',
               'Rafaela','Sergio','Tatiana','Vitor'])[(random()*19)::int + 1]        AS fn,
        (ARRAY['Silva','Santos','Oliveira','Souza','Rodrigues','Ferreira','Alves','Pereira',
               'Lima','Gomes','Costa','Ribeiro','Martins','Carvalho','Almeida','Lopes',
               'Soares','Fernandes','Vieira','Barbosa'])[(random()*19)::int + 1]     AS ln,
        (ARRAY['gmail.com','hotmail.com','outlook.com','uol.com.br',
               'yahoo.com'])[(random()*4)::int + 1]                                  AS domain,
        (ARRAY['BR','BR','BR','BR','BR','BR','BR','PT','US','AR'])[(random()*9)::int + 1] AS ct,
        (ARRAY['Sao Paulo','Rio de Janeiro','Belo Horizonte','Curitiba','Porto Alegre',
               'Recife','Salvador','Fortaleza','Brasilia','Campinas'])[(random()*9)::int + 1] AS city,
        random()                  AS r_phone,
        11 + (random()*88)::int   AS ddd,
        (random()*99999999)::int  AS phone_num,
        (random()*16000)::int     AS birth_offset,
        random()                  AS r_city,
        random()                  AS r_tier,
        random()                  AS r_active,
        random()*900              AS days_ago
    FROM generate_series(1, 5000) AS g
    OFFSET 0
) AS s;

-- ---------------------------------------------------------------------
-- products: 500 linhas
--   ~20% sem descricao e ~15% sem peso cadastrado
-- ---------------------------------------------------------------------
INSERT INTO ecommerce.products
    (sku, name, description, category_id, price, cost, weight_kg, stock_qty, tags, attributes, is_active, created_at)
SELECT
    'SKU-' || lpad(s.g::text, 6, '0'),
    s.adj || ' ' || s.noun || ' ' || s.suffix,
    CASE WHEN s.r_desc < 0.80
         THEN 'Produto ' || s.noun || ' da linha ' || s.adj || '. Item de demonstracao gerado automaticamente.'
    END,
    s.cat_id,
    round(s.price_raw::numeric, 2),
    round(s.cost_raw::numeric, 2),
    CASE WHEN s.r_weight < 0.85 THEN round(s.weight_raw::numeric, 3) END,
    s.stock,
    ARRAY[s.tag1, s.tag2],
    jsonb_build_object(
        'cor',            s.cor,
        'tamanho',        s.tamanho,
        'garantia_meses', s.garantia,
        'origem',         s.origem
    ),
    s.r_active < 0.90,
    now() - INTERVAL '1 day' * s.days_ago
FROM (
    SELECT
        g,
        (ARRAY['Smart','Eco','Turbo','Compacto','Premium','Urbano','Classico','Digital',
               'Portatil','Resistente'])[(random()*9)::int + 1]                       AS adj,
        (ARRAY['Fone','Teclado','Camiseta','Tenis','Panela','Livro','Halter','Serum',
               'Notebook','Celular','Mochila','Cafeteira'])[(random()*11)::int + 1]   AS noun,
        (ARRAY['Pro','Max','Lite','Plus','Classic','Ultra'])[(random()*5)::int + 1]   AS suffix,
        (ARRAY['novidade','promocao','frete-gratis','importado',
               'best-seller'])[(random()*4)::int + 1]                                 AS tag1,
        (ARRAY['nacional','premium','entrada','recondicionado'])[(random()*3)::int + 1] AS tag2,
        (ARRAY['preto','branco','azul','vermelho','cinza','verde'])[(random()*5)::int + 1] AS cor,
        (ARRAY['P','M','G','GG','unico'])[(random()*4)::int + 1]                      AS tamanho,
        (ARRAY['BR','CN','US'])[(random()*2)::int + 1]                                AS origem,
        (random()*24)::int        AS garantia,
        (random()*13)::int + 1    AS cat_id,
        random() * 1900 + 25      AS price_raw,
        random() * 900 + 10       AS cost_raw,
        random()                  AS r_desc,
        random()                  AS r_weight,
        random() * 12 + 0.1       AS weight_raw,
        (random()*500)::int       AS stock,
        random()                  AS r_active,
        random()*700              AS days_ago
    FROM generate_series(1, 500) AS g
    OFFSET 0
) AS s;

-- ---------------------------------------------------------------------
-- orders: 20.000 linhas nos ultimos 18 meses
-- ---------------------------------------------------------------------
-- O "OFFSET 0" e uma barreira de otimizacao: sem ele o planner faz pull-up
-- do subquery e passa a reavaliar random() por linha de customers, virando
-- um filtro que quase nunca casa (o INSERT sai com zero linhas).
INSERT INTO ecommerce.orders
    (customer_id, order_date, status, payment_method, shipping_city, shipping_country, discount_amount)
SELECT
    c.customer_id,
    now() - INTERVAL '1 day' * s.days_ago,
    CASE
        WHEN s.r_status < 0.62 THEN 'delivered'
        WHEN s.r_status < 0.75 THEN 'shipped'
        WHEN s.r_status < 0.86 THEN 'paid'
        WHEN s.r_status < 0.93 THEN 'pending'
        WHEN s.r_status < 0.98 THEN 'cancelled'
        ELSE 'refunded'
    END,
    (ARRAY['credit_card','pix','boleto','debit_card','paypal'])[s.r_pay],
    c.city,
    c.country,
    CASE WHEN s.r_disc < 0.30 THEN round((s.r_disc * 260)::numeric, 2) ELSE 0 END
FROM (
    SELECT
        (random() * 4999)::int + 1 AS cid,
        random() * 540             AS days_ago,
        random()                   AS r_status,
        (random() * 4)::int + 1    AS r_pay,
        random()                   AS r_disc
    FROM generate_series(1, 20000)
    OFFSET 0
) AS s
JOIN ecommerce.customers c ON c.customer_id = s.cid;

-- ---------------------------------------------------------------------
-- order_items: 1 a 3 itens por pedido (~70% de chance por slot)
-- ---------------------------------------------------------------------
INSERT INTO ecommerce.order_items (order_id, product_id, quantity, unit_price)
SELECT x.order_id, x.product_id, x.quantity, p.price
FROM (
    SELECT
        o.order_id,
        (random() * 499)::int + 1 AS product_id,
        (random() * 4)::int + 1   AS quantity
    FROM ecommerce.orders o
    CROSS JOIN generate_series(1, 3) AS slot
    WHERE random() < 0.70
    OFFSET 0   -- mesma barreira: fixa product_id antes do join com products
) AS x
JOIN ecommerce.products p ON p.product_id = x.product_id;

-- garante ao menos 1 item em todo pedido que ficou vazio pelo sorteio
INSERT INTO ecommerce.order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, p.product_id, 1, p.price
FROM ecommerce.orders o
JOIN ecommerce.products p ON p.product_id = (o.order_id % 500) + 1
WHERE NOT EXISTS (
    SELECT 1 FROM ecommerce.order_items oi WHERE oi.order_id = o.order_id
);

-- ---------------------------------------------------------------------
-- consolida total_amount a partir dos itens
-- ---------------------------------------------------------------------
UPDATE ecommerce.orders o
SET total_amount = GREATEST(t.subtotal - o.discount_amount, 0)
FROM (
    SELECT order_id, SUM(line_total) AS subtotal
    FROM ecommerce.order_items
    GROUP BY order_id
) AS t
WHERE t.order_id = o.order_id;

-- ---------------------------------------------------------------------
-- payments: apenas para pedidos que sairam de 'pending'/'cancelled'
-- ---------------------------------------------------------------------
INSERT INTO ecommerce.payments (order_id, amount, method, status, paid_at)
SELECT
    o.order_id,
    o.total_amount,
    o.payment_method,
    CASE WHEN o.status = 'refunded' THEN 'refunded' ELSE 'approved' END,
    o.order_date + INTERVAL '1 hour' * (random() * 48)
FROM ecommerce.orders o
WHERE o.status IN ('paid','shipped','delivered','refunded');

ANALYZE;
