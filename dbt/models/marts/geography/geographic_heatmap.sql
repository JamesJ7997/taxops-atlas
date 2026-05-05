with 
returns as (
    select 
        r.*,
        o.region_id as office_region_id,
        o.region_name as office_region_name,
        o.zip_code as office_zip,
        c.zip_code as customer_zip,
        c.region_id as customer_region_id,
        c.region_name as customer_region_name,
        case when o.zip_code = c.zip_code then 1 else 0 end as is_local
    from {{ ref('fct_returns') }} r
    left join {{ ref('dim_customers') }} c on r.customer_id = c.customer_id
    -- join to office to get the office zip and region
    left join {{ ref('dim_offices') }} o on r.office_id = o.office_id
)

select 
    office_zip,
    office_region_id,
    office_region_name,

    -- Customer density
    count(distinct customer_id) as customer_count,


    -- Business performance (from returns)
    count(*) as returns_filed,

    -- Relationship counts
    sum(is_local) as local_returns_count,
    sum(case when not is_local::Boolean then 1 else 0 end) as remote_returns_count,

    -- Financial metrics
    sum(agi) as total_agi,
    avg(agi) as avg_agi_per_return,
    sum(expected_refund) as total_refund,
    avg(expected_refund) as avg_refund,

    -- Quality metrics
    sum(case when status = 'Accepted' then 1 else 0 end) as accepted_count,
    sum(case when status = 'Rejected' then 1 else 0 end) as rejected_count,
    round(100.0 * sum(case when status = 'Accepted' then 1 else 0 end) / count(*), 2) as acceptance_rate_pct,

    -- Efficiency metrics
    avg(days_to_first_submit) as avg_days_to_first_submit,
    avg(days_to_completion) as avg_days_to_completion,

    current_timestamp as calculated_at
from returns
group by office_zip, office_region_id, office_region_name