INSTALL postgres;
LOAD postgres;


-- Attach the Postgres warehouse as a DuckDB source
-- Format: ATTACH 'connection_string' AS alias (TYPE POSTGRES, READ_ONLY);
ATTACH IF NOT EXISTS 'postgresql://taxops_analytics:taxops_analytics@docker_analytics_postgres:5432/taxops_analytics' AS taxops_db (TYPE POSTGRES, READ_ONLY);
