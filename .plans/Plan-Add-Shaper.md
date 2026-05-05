
## Plan: Add Shaper and Docker tooling separation

### TL;DR
Create a dedicated tooling image and service, keep Dockerfile_user_code focused on Dagster runtime, and add separate Docker Compose services for analytics Postgres and Taleshape Shaper.

### Steps
1. Add `docker_analytics_postgres` to docker-compose.yaml
   - Use `postgres:15`
   - Set environment variables like `POSTGRES_USER=analytics`, `POSTGRES_PASSWORD=analytics`, `POSTGRES_DB=analytics`
   - Map a host port such as `5433:5432`
   - Add a healthcheck

2. Add `docker_shaper` to docker-compose.yaml
   - Use the appropriate Shaper Docker image (`taleshape/shaper:latest` or the correct official image)
   - Configure it to connect to `docker_analytics_postgres`
   - Expose a browser port such as `8080:8080`
   - Add persistent volume(s) for Shaper config and metadata
   - Add `depends_on` for `docker_analytics_postgres`

3. Keep Dockerfile_user_code focused on Dagster
   - Continue installing `dagster`, `dagster-postgres`, `dagster-docker`
   - Continue copying pyproject.toml and src
   - Keep `PYTHONPATH` and working directory settings for definitions.py

4. Create a new `Dockerfile_tools`
   - Base from `python:3.13-slim`
   - Install `uv`
   - Install `dbt-core`, `dbt-postgres`, `dbt-duckdb` as needed
   - Optionally include any CLI tools needed for Shaper or dbt work
   - Copy project files or mount volumes as appropriate for tooling workflows

5. Add a new `docker_tools` service to docker-compose.yaml
   - Use `Dockerfile_tools`
   - Mount the project workspace if you want the container to run commands against source files
   - Optionally expose nothing if it is only used for CLI work

6. Update README.md
   - Document the new analytics Postgres and Shaper services
   - Explain how to start the stack with Docker Compose
   - Explain how to access Dagster UI and Shaper UI

7. Verify the stack
   - Run `docker compose up -d`
   - Confirm `docker ps` shows:
     - Dagster metadata DB
     - Dagster user code service
     - Dagster webserver
     - Dagster daemon
     - analytics Postgres
     - Shaper
   - Confirm browser access:
     - Dagster UI on `localhost:3000`
     - Shaper UI on `localhost:8080`
   - Confirm Shaper can connect to the analytics Postgres instance

### Relevant files
- docker-compose.yaml
- Dockerfile_user_code
- README.md
- new `Dockerfile_tools`

### Verification
1. `docker compose up -d` starts all expected containers.
2. `docker logs docker_shaper` shows successful connection to `docker_analytics_postgres`.
3. Dagster still connects to its metadata DB and loads `taxops_atlas` via gRPC on port `4000`.
4. Shaper is reachable in the browser and can read/write analytics data.

### Notes
- Dockerfile_user_code remains the Dagster runtime image.
- `Dockerfile_tools` holds `uv` and dbt tooling.
- Shaper runs in its own container and uses a separate analytics database.