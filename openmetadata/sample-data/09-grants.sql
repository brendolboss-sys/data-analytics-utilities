-- =====================================================================
-- Usuario somente-leitura para o conector do OpenMetadata.
-- Boa pratica: o catalogo nunca precisa de escrita na fonte.
-- Credencial: om_reader / om_reader_pwd  (banco de demo, local)
--
-- Numerado como 09 para rodar depois de todos os scripts que criam
-- objetos: o GRANT so alcanca o que ja existe.
-- =====================================================================

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'om_reader') THEN
        CREATE ROLE om_reader LOGIN PASSWORD 'om_reader_pwd';
    END IF;
END
$$;

-- GRANT CONNECT exige o nome literal do banco; resolvido em tempo de execucao
DO $$
BEGIN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO om_reader', current_database());
END
$$;

GRANT USAGE  ON SCHEMA ecommerce, analytics, bronze, silver, gold TO om_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA ecommerce, analytics, bronze, silver, gold TO om_reader;

-- objetos criados depois deste script tambem ficam legiveis
ALTER DEFAULT PRIVILEGES IN SCHEMA ecommerce GRANT SELECT ON TABLES TO om_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA analytics GRANT SELECT ON TABLES TO om_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA bronze    GRANT SELECT ON TABLES TO om_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA silver    GRANT SELECT ON TABLES TO om_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA gold      GRANT SELECT ON TABLES TO om_reader;

-- necessario para os workflows de Usage/Query Log lerem pg_stat_statements
GRANT pg_read_all_stats TO om_reader;
