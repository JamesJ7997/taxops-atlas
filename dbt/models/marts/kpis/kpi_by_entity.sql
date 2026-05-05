select 
    tax_year,
    region_id,
    region_name,
    entity_id,
    entity_name,

    sum(total_returns) as total_returns,
    sum(unique_customers) as unique_customers,
    sum(unique_preparers) as unique_preparers,
    sum(case when total_returns > 0 then 1 else 0 end) as active_offices,

    sum(total_agi) as total_agi,
    avg(avg_agi) as avg_agi,
    sum(total_refund) as total_refund,
    avg(avg_refund) as avg_refund,

    sum(accepted_count) as accepted_count,
    sum(rejected_count) as rejected_count,
    sum(walkout_count) as walkout_count,
    sum(pending_count) as pending_count,

    round(100.0 * sum(submitted_count) / sum(total_returns), 2) as submission_rate_pct,
    round(100.0 * sum(accepted_count) / sum(total_returns), 2) as acceptance_rate_pct,

    avg(avg_days_to_first_submit) as avg_days_to_first_submit,
    avg(avg_days_to_completion) as avg_days_to_completion,

    sum(simple_returns) as simple_returns,
    sum(complex_returns) as complex_returns,
    sum(business_returns) as business_returns,

    current_timestamp as calculated_at
from {{ ref('kpi_by_office') }}
group by tax_year, region_id, region_name, entity_id, entity_name