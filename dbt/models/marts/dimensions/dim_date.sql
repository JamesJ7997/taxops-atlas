with date_series as (
    select date_day::date as date_day 
    from generate_series('2023-01-01', '2025-12-31', '1 day'::interval) as date_day
)
select 
    date_day as date_id,

    -- Calendar components
    extract(year from date_day)::int as calendar_year,
    extract(month from date_day)::int as calendar_month,
    extract(day from date_day)::int as calendar_day,
    to_char(date_day, 'Month') as month_name,
    to_char(date_day, 'Mon') as month_abbrev,
    extract(quarter from date_day)::int as calendar_quarter,
    'Q' || extract(quarter from date_day)::int as quarter_name,
    extract(week from date_day)::int as calendar_week,
    extract(dow from date_day)::int as day_of_week,
    to_char(date_day, 'Day') as day_name,

    --Boolean flags
    extract(dow from date_day) in (0, 6) as is_weekend,
    date_day = current_date as is_today,

    -- Tax season specific
    (extract(month from date_day) in(1, 2, 3)) 
        or (extract(month from date_day) = 4 and extract(day from date_day) <= 15) as is_tax_season,
        
    (extract(month from date_day) in(2, 3)) 
        or (extract(month from date_day) = 4 and extract(day from date_day) <= 15) as is_peak_season,
        
    case 
        when (extract(month from date_day) in(1, 2, 3)) 
             or (extract(month from date_day) = 4 and extract(day from date_day) <= 15)
        then (date_day - date_trunc('year', date_day)::date)::int + 1
    end as day_of_season,

    case 
        when (extract(month from date_day) in(1, 2, 3)) 
             or (extract(month from date_day) = 4 and extract(day from date_day) <= 15)
        then ((date_day - date_trunc('year', date_day)::date)::int / 7) + 1
    end as week_of_season,

    current_timestamp as created_at
from date_series
