with returns as (
    select r.*,
        d.office_name,
        d.entity_id,
        d.entity_name, 
        d.region_id,
        d.region_name,
        p.full_name as preparer_name,
        p.preparer_id || '(' || p.full_name || ')' || ' > ' || d.hierarchy_path as hierarchy_path
    from {{ ref('fct_returns') }} r
    left join {{ ref('dim_offices') }} d on r.office_id = d.office_id
    left join {{ ref('dim_preparers') }} p on r.preparer_id = p.preparer_id
)
select 
    -- Time period ( for future partitioning )
    tax_year,

    -- Other grains
    preparer_id,
    preparer_name,
    office_id,
    office_name,
    entity_id,
    entity_name,
    region_id,
    region_name,
    hierarchy_path,

    -- Volume metrics 
    count(*) as total_returns,
    count(distinct customer_id) as unique_customers,

    -- Return Type mix
    sum(case when return_type = 'Simple' then 1 else 0 end) as simple_returns,
    sum(case when return_type = 'Complex' then 1 else 0 end) as complex_returns,
    sum(case when return_type = 'Business' then 1 else 0 end) as business_returns,

    -- Financial metrics
    sum(agi) as total_agi,
    avg(agi) as avg_agi,
    sum(expected_refund) as total_refund,
    avg(expected_refund) as avg_refund,

    -- Quality metrics 
    sum(case when first_submitted_at is not null then 1 else 0 end) as submitted_count,
    sum(case when status = 'Accepted' then 1 else 0 end) as accepted_count,
    sum(case when status = 'Rejected' then 1 else 0 end) as rejected_count,
    sum(case when status = 'Walkout' then 1 else 0 end) as walkout_count,
    sum(case when status = 'Pending' then 1 else 0 end) as pending_count,

    -- Quality rates
    round(100.0 * sum(case when status = 'Accepted' then 1 else 0 end) / count(*), 2) as acceptance_rate_pct,
    round(100.0 * sum(case when status = 'Rejected' then 1 else 0 end) / count(*), 2) as rejection_rate_pct,
    round(100.0 * sum(case when status = 'Walkout' then 1 else 0 end) / count(*), 2) as walkout_rate_pct,
    round(100.0 * sum(case when first_submitted_at is not null then 1 else 0 end) / count(*), 2) as submission_rate_pct,

    -- Efficiency Metrics
    avg(days_to_first_submit) as avg_days_to_first_submit,
    avg(days_to_completion) as avg_days_to_completion,

    current_timestamp as calculated_at
from returns
group by 
    tax_year,
    preparer_id,
    preparer_name,
    office_id,
    office_name,
    entity_id,
    entity_name,
    region_id,
    region_name,
    hierarchy_path


