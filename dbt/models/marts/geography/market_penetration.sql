with 
returns as (
    select 
        r.office_id,
        r.customer_id,
        o.zip_code as office_zip,
        c.zip_code as customer_zip,
        case when o.zip_code = c.zip_code then 1 else 0 end as is_local
    from {{ ref('fct_returns') }} r
    left join {{ ref('dim_customers') }} c on r.customer_id = c.customer_id
    -- join to office to get the office zip and region
    left join {{ ref('dim_offices') }} o on r.office_id = o.office_id
)
select 
    office_id,

    -- Customer Counts
    count(distinct customer_id) as customer_count,
    sum(is_local) as local_customer_count,
    sum(case when not is_local::Boolean then 1 else 0 end) as remote_customer_count,

    -- Ratios
    round(100.0 * sum(is_local) / count(*), 2) as local_penetration_pct,
    round(100.0 * sum(case when not is_local::Boolean then 1 else 0 end) / count(*), 2) as remote_penetration_pct,

    current_timestamp as calculated_at
from returns 
group by office_id
