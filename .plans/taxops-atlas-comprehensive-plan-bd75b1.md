# TaxOps Atlas: Comprehensive Implementation Plan

Build a complete executive analytics platform for a tax return company using Dagster orchestration, dbt transformations, Postgres medallion architecture, and Shaper dashboards—packaged in Docker for reproducibility as a portfolio project.

---

## Rules

- Always be concise and clear
- Only give instructions and explanations, not code unless explicitly asked

## Phase 1: Foundation & dbt Project Setup ✅ COMPLETED

**Goal**: Initialize dbt project structure and integrate with Dagster

**Tasks**:
- [x] Create `dbt/` directory with standard dbt project structure (models/, seeds/, snapshots/, tests/, macros/)
- [x] Configure `dbt_project.yml` with proper naming and Postgres adapter settings
  - 4-schema medallion: bronze (raw), staging (cleaned), silver (dimensions/facts), gold (KPIs)
  - Custom `generate_schema_name` macro for clean schema names
- [x] Create `profiles.yml` for Docker environment connecting to `docker_analytics_postgres`
- [x] Add `sources.yml` defining bronze layer sources (raw_regions, raw_entities, raw_offices, raw_customers, raw_preparers, raw_returns)
- [ ] Create Dagster dbt assets that load the dbt project (using `dagster-dbt`)
- [x] Verify dbt can connect and run `dbt deps`, `dbt compile` from the tools container

**Success Criteria**: ✅ `dbt debug` connects successfully; dbt models compile and run

---

## Phase 2: Silver Layer - Cleaning & Dimensional Models

**Goal**: Build cleaned, enriched models forming the silver layer with star schema foundation

**Tasks**:

### 2.1 Staging Models (`models/staging/`) ✅ COMPLETED
- [x] `stg_customers.sql` — clean names, validate emails, standardize phone numbers, flag valid email format
- [x] `stg_preparers.sql` — clean names, validate emails, calculate tenure/seniority indicators
- [x] `stg_offices.sql` — enrich with full geographic hierarchy (region → entity → office), create hierarchy_path
- [x] `stg_returns.sql` — status grouping (Completed/In Progress/Exception/Draft), refund categories, processing time metrics (days_to_first_submit, days_to_completion, revision_days)

### 2.2 Dimension Models (`models/marts/dimensions/`) ✅ COMPLETED
- [x] `dim_customers.sql` — customer attributes, data quality flags
- [x] `dim_preparers.sql` — preparer attributes with tenure calculation
- [x] `dim_offices.sql` — geographic dimension with full hierarchy and drilldown path
- [ ] `dim_date.sql` — date dimension with tax-season flags, fiscal periods, filing deadlines (deferred)

### 2.3 Fact Model (`models/marts/facts/`) ✅ COMPLETED
- [x] `fct_returns.sql` — central fact table grain: one row per return, all foreign keys (office_id, customer_id, preparer_id), all measures (agi, refund, processing times, status)

**Success Criteria**: ✅ All silver models materialized; Bronze → Staging → Silver lineage established

---

## Phase 3: Gold Layer - Executive Analytics

**Goal**: Create business-level aggregations for executive dashboards

**Tasks**:

### 3.1 Executive KPI Models (`models/marts/kpis/`) ✅ COMPLETED
- [x] `kpi_by_office.sql` — detail grain KPIs aggregating from fct_returns + dim_offices
  - Volume: total_returns, unique_customers, unique_preparers
  - Financial: total_agi, avg_agi, total_refund
  - Quality: acceptance_rate_pct, submission_rate_pct, walkout_count, rejected_count
  - Efficiency: avg_days_to_first_submit, avg_days_to_completion
  - Complexity mix: simple/complex/business returns
- [x] `kpi_by_region.sql` — regional rollup aggregating from kpi_by_office
- [x] `kpi_overview.sql` — company total aggregating from kpi_by_office
- [x] `kpi_by_entity.sql` — entity-level KPIs aggregating from kpi_by_office

### 3.2 Preparer Performance Models (`models/marts/preparer_performance/`) ✅ COMPLETED
- [x] `prep_performance.sql` — consolidated preparer metrics (volume, quality, efficiency, financial)
  - Volume: total_returns, unique_customers, return type mix
  - Quality: acceptance/rejection/walkout rates, submission rate
  - Efficiency: avg_days_to_first_submit, avg_days_to_completion
  - Financial: total_agi, avg_agi, total_refund, avg_refund

### 3.3 Geographic & Office Analysis (`models/marts/geography/`)
- [x] `geographic_heatmap.sql` — zip-code level analysis of customer density and performance
- [x] `market_penetration.sql` — local vs remote customer ratios by office/region

### 3.4 Seasonal & Trend Analysis (`models/marts/trends/`) ✅ COMPLETED
- [x] `daily_filing_volume.sql` — time-series of returns filed by day with rolling averages
- [x] `seasonal_patterns.sql` — peak period analysis (Jan-Apr), week-over-week trends
- [x] `return_type_trends.sql` — shifts in return complexity mix over time

**Success Criteria**: All gold models materialize; business logic tests validate calculations; Dagster shows complete lineage bronze → silver → gold

---

## Phase 4: Dagster Orchestration & Asset Refactoring

**Goal**: Convert from ops/jobs to modern Software-Defined Assets with full lineage

**Tasks**:
- [ ] Refactor `seed_bronze.py` to use `@asset` decorators with explicit deps
- [ ] Create `assets/dbt_assets.py` loading all dbt models as Dagster assets
- [ ] Define partition strategy (e.g., daily partitions for incremental processing)
- [ ] Create `jobs.py` with logical job groupings (daily_ingestion, weekly_reporting, etc.)
- [ ] Add `schedules.py` with realistic schedules (daily at 6am for ingestion)
- [ ] Create `sensors.py` for triggering downstream jobs on asset completion
- [ ] Define `resources.py` for database connections and configuration
- [ ] Update `definitions.py` to use `Definitions` class with all assets, jobs, schedules

**Success Criteria**:  Dagster UI shows full asset graph with lineage; jobs can be materialized end-to-end; schedules appear in UI

---

## Phase 5: Shaper Dashboards 🔄 IN PROGRESS

**Goal**: Build executive dashboards using Shaper on the dbt models

**Tasks**:
- [x] Configure Shaper connection to Postgres via `init.sql`
- [x] Start Shaper container (accessible at http://localhost:8087)
- [ ] Create Shaper queries for Executive Overview (kpi_overview metrics)
- [ ] Create Shaper queries for Regional Performance (kpi_by_region drill-down)
- [ ] Create Shaper queries for Office Operations (kpi_by_office filters)

### 5.3 Office/Geographic Dashboard
- [ ] Map visualization (or geographic table) showing office performance
- [ ] Office scorecard with all key metrics
- [ ] Customer density analysis by zip code
- [ ] Drilldown: office → preparers → individual returns

### 5.4 Seasonal Trends Dashboard
- [ ] Daily filing volume time-series chart
- [ ] Seasonal comparison (2024 vs prior year if data available)
- [ ] Return type mix pie/bar chart over time
- [ ] Peak period heatmap (day-of-week vs week-of-season)

**Success Criteria**: All 4 dashboards load in Shaper; drilldowns work; data refreshes when Dagster runs complete

---

## Phase 6: Testing & Quality

**Goal**: Comprehensive test coverage for data quality and reliability

**Tasks**:

### 6.1 dbt Tests (`tests/`)
- [ ] Schema tests: not_null, unique, relationships on all models
- [ ] Generic tests on key columns (positive AGI, valid email format, etc.)
- [ ] Custom data tests for business logic (acceptance rates between 0-1, etc.)
- [ ] Source freshness tests on bronze tables

### 6.2 Python Tests (`tests/`)
- [ ] Unit tests for seed functions (mock database connections)
- [ ] Integration tests for database utilities
- [ ] Dagster asset tests using `materialize_to_memory`

### 6.3 Shaper Validation
- [ ] SQL query validation for all dashboard queries
- [ ] Data freshness indicators on dashboards

**Success Criteria**: `dbt test` passes all tests; `pytest` passes; test coverage > 80%

---

## Phase 7: Documentation & GitHub Repository

**Goal**: Professional portfolio presentation

**Tasks**:
- [ ] Create GitHub repository `taxops-atlas`
- [ ] Write comprehensive `README.md` with:
  - Architecture diagram (text or ASCII)
  - Setup instructions for Docker
  - Dagster UI guide
  - Dashboard screenshots
  - dbt lineage description
- [ ] Add `ARCHITECTURE.md` explaining medallion design decisions
- [ ] Document dbt models in `dbt docs`
- [ ] Add `.env.example` for environment variables
- [ ] Create `Makefile` or `justfile` for common commands (up, down, test, docs)
- [ ] Add GitHub Actions workflow for CI (dbt tests, Python tests)

**Success Criteria**: Repository is public and well-documented; anyone can clone and run with `docker compose up`

---

## Phase 8: Advanced Features (Stretch Goals)

**Goal**: Add polish and advanced capabilities

**Tasks**:
- [ ] Add dbt snapshots for SCD Type 2 tracking (customer changes, preparer reassignments)
- [ ] Implement incremental models for large tables (raw_returns 50K+ rows)
- [ ] Add Dagster partitions for backfill capabilities
- [ ] Create alerting assets that notify on data quality failures
- [ ] Add dbt exposures for Shaper dashboards (documentation linking models to dashboards)
- [ ] Create macro library for common transformations (revenue calculations, date math)

**Success Criteria**: Advanced features demonstrate production-ready thinking

---

## Session Estimates

| Phase | Estimated Sessions | Cumulative |
|-------|-------------------|------------|
| 1: dbt Foundation | 1 | 1 |
| 2: Silver Layer | 1-2 | 2-3 |
| 3: Gold Layer | 1-2 | 3-5 |
| 4: Dagster Orchestration | 1 | 4-6 |
| 5: Shaper Dashboards | 1-2 | 5-8 |
| 6: Testing | 1 | 6-9 |
| 7: Documentation/GitHub | 1 | 7-10 |
| 8: Advanced Features | 1-2 | 8-12 |

**Total**: 8-12 sessions for comprehensive implementation

---

## Immediate Next Steps

1. **Initialize dbt project** — run `dbt init` from tools container, configure profiles
2. **Create first staging model** — `stg_customers.sql` as proof-of-concept
3. **Wire up Dagster dbt assets** — verify integration works end-to-end

---

## Key Design Decisions

- **All transformations in dbt**: User explicitly wants to learn dbt; Dagster only orchestrates
- **Star schema in silver**: Proven dimensional modeling pattern; enables flexible gold-layer aggregations
- **Docker-first**: Entire stack containerized for portfolio reproducibility
- **Shaper as endpoint**: DuckDB-powered dashboards on Postgres warehouse; executive-friendly UI
- **Comprehensive scope**: Demonstrates full data platform skills for portfolio impact
