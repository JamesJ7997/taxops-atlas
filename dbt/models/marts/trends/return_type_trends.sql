with
-- Weekly volume by return type
weekly_by_type as (
    select 
        dd.week_of_season,
        r.return_type,
        count(*) as volume
    from {{ ref('fct_returns') }} r
    join {{ ref('dim_date') }} dd on r.created_at::date = dd.date_id
    where dd.is_tax_season
    group by 1, 2
)

-- Pivot to wide format (easier for BI charts)
, weekly_pivot as (
    select 
        week_of_season,
        sum(case when return_type = 'Simple' then volume else 0 end) as simple_count,
        sum(case when return_type = 'Complex' then volume else 0 end) as complex_count,
        sum(case when return_type = 'Business' then volume else 0 end) as business_count,
        sum(volume) as total_count
    from weekly_by_type
    group by week_of_season
)

-- Calculate mix percentages and trends
, weekly_mix as (
    select 
        week_of_season,
        simple_count,
        complex_count,
        business_count,
        total_count,
        -- Weekly mix percentages
        round(100.0 * simple_count / total_count, 1) as simple_pct,
        round(100.0 * complex_count / total_count, 1) as complex_pct,
        round(100.0 * business_count / total_count, 1) as business_pct
    from weekly_pivot
)

, weekly_trends as (
    select 
        *,
        -- Week-over-week shift in mix (percentage point change)
        lag(simple_pct) over(order by week_of_season) as prior_week_simple_pct,
        lag(complex_pct) over(order by week_of_season) as prior_week_complex_pct
    from weekly_mix
)

select 
    *,
    -- Week-over-week shift in mix (percentage point change)
    round(simple_pct - prior_week_simple_pct, 1) as simple_mix_change,
    round(complex_pct - prior_week_complex_pct, 1) as complex_mix_change,
    current_timestamp as calculated_at
from weekly_trends
order by week_of_season