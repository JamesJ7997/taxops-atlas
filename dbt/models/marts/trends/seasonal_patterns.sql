with daily_base as (
    -- Reuse logic from daily_filing_volume or select from it 
    select 
        r.created_at::Date as ref_date,
        count(*) as started_count,
        count(*) filter(where r.first_submitted_at is not null) as submitted_count,
        count(*) filter(where r.status_group = 'Completed') as completed_count
    from {{ ref('fct_returns') }} r
    join {{ ref('dim_date') }} dd on r.created_at::Date = dd.date_id
    where dd.is_tax_season -- focus on Jan-Apr only
    group by 1
)

-- Daily enriched with date attributes and rolling averages 
, daily_patterns as (
    select 
        b.ref_date,
        dd.day_of_week,
        dd.day_name,
        dd.is_weekend,
        dd.day_of_season,
        dd.week_of_season,
        dd.is_peak_season,
        b.started_count,
        b.submitted_count,
        b.completed_count,
        -- 7-day rolling averages
        avg(b.started_count) over(order by b.ref_date rows between 6 preceding and current row) as started_7day_avg,
        avg(b.submitted_count) over(order by b.ref_date rows between 6 preceding and current row) as submitted_7day_avg,
        avg(b.completed_count) over(order by b.ref_date rows between 6 preceding and current row) as completed_7day_avg
    from daily_base b
    join {{ ref('dim_date') }} dd on b.ref_date = dd.date_id
)

-- Weekly aggregation for executive summary
, weekly_patterns as (
    select 
        week_of_season,
        min(ref_date) as week_start_date,
        max(ref_date) as week_end_date,
        sum(started_count) as weekly_started,
        sum(submitted_count) as weekly_submitted,
        sum(completed_count) as weekly_completed,
        -- Week_over_week prior values
        lag(sum(started_count)) over(order by week_of_season) as prior_week_started,
        lag(sum(submitted_count)) over(order by week_of_season) as prior_week_submitted,
        lag(sum(completed_count)) over(order by week_of_season) as prior_week_completed
    from daily_patterns
    group by week_of_season
)

-- Weekly with growth rates
, weekly_with_growth as (
    select 
        *,
        round(100.0 * (weekly_started - prior_week_started) / nullif(prior_week_started, 0), 1) as wow_started_growth_pct,
        round(100.0 * (weekly_submitted - prior_week_submitted) / nullif(prior_week_submitted, 0), 1) as wow_submitted_growth_pct,
        round(100.0 * (weekly_completed - prior_week_completed) / nullif(prior_week_completed, 0), 1) as wow_completed_growth_pct
    from weekly_patterns
)

-- Return weekly executive view as primary output
select 
    week_of_season,
    week_start_date,
    week_end_date,
    weekly_started,
    weekly_submitted,
    weekly_completed,
    prior_week_started,
    wow_started_growth_pct,
    prior_week_submitted,
    wow_submitted_growth_pct,
    prior_week_completed,
    wow_completed_growth_pct,
    current_timestamp as calculated_at
from weekly_with_growth
order by week_of_season