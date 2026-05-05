# Plan: Seed Bronze Layer

## Overview

Seed `docker_analytics_postgres` with Bronze raw data from Python scripts:
- `database_init.py`
- `seed_hierarchy.py`
- `seed_people.py`
- `seed_returns.py`

Schema: `bronze`
Tables:
- `bronze.raw_regions`
- `bronze.raw_entities`
- `bronze.raw_offices`
- `bronze.raw_customers`
- `bronze.raw_preparers`
- `bronze.raw_returns`

## Steps

1. **Copy seed files into the repo**
   - Place the Python scripts in a project folder such as `src/taxops_atlas/seeds/`.

2. **Create a shared analytics DB connection helper**
   - Add a module like `src/taxops_atlas/db/connection.py`.
   - Connect to:
     - host: `docker_analytics_postgres`
     - port: `5432`
     - database: `taxops_analytics`
     - user: `taxops_analytics`
     - password: `taxops_analytics`

3. **Implement `database_init.py` as idempotent**
   - Create schema `bronze` if not exists.
   - Create each raw table if not exists.
   - Use `CREATE TABLE IF NOT EXISTS`.
   - Use deterministic key logic or safe truncate/upsert semantics.

4. **Implement seed scripts targeting Bronze**
   - `seed_hierarchy.py`
     - populate `bronze.raw_regions`
     - populate `bronze.raw_entities`
     - populate `bronze.raw_offices`
   - `seed_people.py`
     - populate `bronze.raw_customers`
     - populate `bronze.raw_preparers`
   - `seed_returns.py`
     - populate `bronze.raw_returns`

5. **Make each script idempotent**
   - Use `DELETE FROM ...` before insert, or
   - use `INSERT ... ON CONFLICT ...` when keys are stable.

6. **Add a Dagster job for the seed workflow**
   - Create a Dagster `@job` in `src/taxops_atlas/defs/`.
   - Use one `@op` for each script:
     - `init_bronze`
     - `seed_hierarchy`
     - `seed_people`
     - `seed_returns`
   - Chain them in sequence.

7. **Ensure Dagster runtime can access analytics DB**
   - Use hostname `docker_analytics_postgres`.
   - Keep credentials aligned with the seed scripts.

8. **Test the seed workflow**
   - Option A: run scripts directly in the tooling container:
     ```bash
     docker compose run --rm docker_tools python src/taxops_atlas/seeds/database_init.py
     docker compose run --rm docker_tools python src/taxops_atlas/seeds/seed_hierarchy.py
     docker compose run --rm docker_tools python src/taxops_atlas/seeds/seed_people.py
     docker compose run --rm docker_tools python src/taxops_atlas/seeds/seed_returns.py
     ```
   - Option B: run the Dagster seed job through Dagster.

9. **Verify results**
   - Confirm the raw tables exist in `docker_analytics_postgres`.
   - Confirm rows are loaded into each `bronze.raw_*` table.

10. **Document the Bronze layer**
    - Update `README.md` with:
      - Bronze schema purpose
      - raw table list
      - seed script commands
      - how to run the pipeline

## Notes

- Bronze is the raw landing zone in 3NF.
- It should be idempotent and safe to rerun.
- This plan prepares the data layer for later Silver/Gold transformations and Shaper dashboards.
