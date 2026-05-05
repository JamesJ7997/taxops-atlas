with returns as (
    select 
        r.return_id,
        r.office_id,
        r.customer_id,
        r.preparer_id,
        r.status,
        r.status_group,
        r.created_at::Date as return_start_date,
        r.first_submitted_at::Date as return_submitted_date,
        r.last_submitted_at::Date as return_last_submitted_date,
        d.office_name,
        d.entity_id,
        d.entity_name, 
        d.region_id,
        d.region_name,
        c.zip_code as customer_zip,
        c.region_id as customer_region_id,
        c.region_name as customer_region_name,
        p.full_name as preparer_full_name,
        dd.calendar_year as started_year,
        dd.calendar_month as started_month,
        dd.calendar_day as started_day,
        ds.calendar_year as submitted_year,
        ds.calendar_month as submitted_month,
        ds.calendar_day as submitted_day,
        dc.calendar_year as completed_year,
        dc.calendar_month as completed_month,
        dc.calendar_day as completed_day
    from {{ ref('fct_returns') }} r
    left join {{ ref('dim_offices') }} d on r.office_id = d.office_id
    left join {{ ref('dim_customers') }} c on r.customer_id = c.customer_id 
    left join {{ ref('dim_preparers') }} p on r.preparer_id = p.preparer_id
    left join {{ ref('dim_date') }} dd on r.created_at::Date = dd.date_id
    left join {{ ref('dim_date') }} ds on r.first_submitted_at::Date = ds.date_id
    left join {{ ref('dim_date') }} dc on r.last_submitted_at::Date = dc.date_id and r.status_group = 'Completed'
)
, daily_volume_started as (
    select 
        return_start_date as ref_date,
        count(*) as volume
    from returns
    group by return_start_date
)
, daily_volume_submitted as (
    select 
        return_submitted_date as ref_date,
        count(*) as volume
    from returns
    where return_submitted_date is not null
    group by return_submitted_date
)
, daily_volume_completed as (
    select 
        return_last_submitted_date as ref_date,
        count(*) as volume
    from returns
    where return_last_submitted_date is not null and status_group = 'Completed'
    group by return_last_submitted_date
)
, daily_volume_all as (
    select coalesce(st.ref_date, su.ref_date, co.ref_date) as vol_ref_date,
        -- daily volumes            
        st.volume as started_volume,
        su.volume as submitted_volume,
        co.volume as completed_volume
    from daily_volume_started st
    full outer join daily_volume_submitted su on st.ref_date = su.ref_date
    full outer join daily_volume_completed co on st.ref_date = co.ref_date
)
, cumulative_volumes as (
    select 
        *,
        sum(started_volume) over(order by vol_ref_date) as cum_started,
        sum(submitted_volume) over(order by vol_ref_date) as cum_submitted,
        sum(completed_volume) over(order by vol_ref_date) as cum_completed
    from daily_volume_all
)
, rolling_averages as (
    select 
        *, 
        -- 7-day rolling averages
        round(avg(started_volume) over(order by vol_ref_date rows between 6 preceding and current row), 0) as started_7day_avg,
        round(avg(submitted_volume) over(order by vol_ref_date rows between 6 preceding and current row), 0) as submitted_7day_avg,
        round(avg(completed_volume) over(order by vol_ref_date rows between 6 preceding and current row), 0) as completed_7day_avg,

        -- 14-day rolling averages
        round(avg(started_volume) over(order by vol_ref_date rows between 13 preceding and current row), 0) as started_14day_avg,
        round(avg(submitted_volume) over(order by vol_ref_date rows between 13 preceding and current row), 0) as submitted_14day_avg,
        round(avg(completed_volume) over(order by vol_ref_date rows between 13 preceding and current row), 0) as completed_14day_avg,

        -- 30-day rolling averages
        round(avg(started_volume) over(order by vol_ref_date rows between 29 preceding and current row), 0) as started_30day_avg,
        round(avg(submitted_volume) over(order by vol_ref_date rows between 29 preceding and current row), 0) as submitted_30day_avg,
        round(avg(completed_volume) over(order by vol_ref_date rows between 29 preceding and current row), 0) as completed_30day_avg
    
    from cumulative_volumes
)
select 
    *, 
    -- rates 
    round(100.0 * cum_submitted / nullif(cum_started, 0), 2) as cum_submission_rate,
    round(100.0 * cum_completed / nullif(cum_started, 0), 2) as cum_completed_rate
from rolling_averages
order by vol_ref_date