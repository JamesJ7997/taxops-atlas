with source as (
    select * from {{ source('bronze', 'raw_returns') }}
),
cleaned as (
    select 
        return_id,
        office_id,
        customer_id,
        preparer_id,
        tax_year,

        -- Standardize filing status 
        initcap(trim(filing_status)) as filing_status,

        -- Return type categorization 
        initcap(trim(return_type)) as return_type,

        -- Status with business logic categorization 
        initcap(trim(status)) as status,

        -- Group statuses for executive reporting
        case status
            when 'Accepted' then 'Completed'
            when 'Submitted' then 'In Progress'
            when 'Rejected' then 'Exception'
            when 'Walkout' then 'Exception'
            else 'Draft'
        end as status_group,

        -- Financial metrics
        agi,
        expected_refund,

        -- Refund Categories for analysis 
        case 
            when expected_refund < 0 then 'Owes'
            when expected_refund = 0 then 'No Refund'
            when expected_refund > 0 and expected_refund <= 1000 then 'Small Refund'
            when expected_refund > 1000 and expected_refund <= 5000 then 'Medium Refund'
            else 'Large Refund'
        end as refund_category,

        -- Processing time calculations 
        created_at,
        first_submitted_at,
        last_submitted_at,

        -- Days to first submission (efficiency metric)
        case
            when first_submitted_at is not null 
            then extract(epoch from (first_submitted_at - created_at)) / 86400
            else null 
        end as days_to_first_submit,

        -- Days from submission to completion (quality metric)
        case
            when last_submitted_at is not null and first_submitted_at is not null
                and last_submitted_at > first_submitted_at
            then extract(epoch from (last_submitted_at - first_submitted_at)) / 86400
            else null 
        end as revision_days,

        -- Was this return revised?
        case 
            when last_submitted_at > first_submitted_at then true
            else false
        end as was_revised,

        -- Days from creation to last submission (total processing time)
        case
            when last_submitted_at is not null and status = 'Accepted'
            then extract(epoch from (last_submitted_at - created_at)) / 86400
            else null 
        end as days_to_completion,

        current_timestamp as loaded_at

    from source
)

select * from cleaned
