with returns as (
    select * from {{ ref('stg_returns') }}
)
select 
    -- primary key
    return_id,

    -- foreigh keys to dimensions
    office_id,
    customer_id,
    preparer_id,

    -- Degenerate dimensions (direct from source) 
    tax_year,
    filing_status,
    return_type,
    status,
    status_group,

    -- Financial measures
    agi,
    expected_refund,
    refund_category,

    -- time dimensions
    created_at,
    first_submitted_at,
    last_submitted_at,

    -- Process measures
    days_to_first_submit,
    revision_days,
    was_revised,
    days_to_completion,

    -- metadata
    loaded_at
from returns