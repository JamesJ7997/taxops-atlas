with preparers as (
    select * from {{ ref('stg_preparers') }}
)
, final as (
    select 
        preparer_id,
        first_name,
        last_name,
        full_name,
        email,

        -- Data quality 
        has_valid_email,

        -- Preparer tenure (days since created)
        current_date - preparer_created_at::date as tenure_days,

        -- Metadata
        preparer_created_at,
        loaded_at
    from preparers
)
select * from final
