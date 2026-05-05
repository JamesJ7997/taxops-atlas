with source as (
    -- Pull raw data from the bronze source 
    select * from {{ source('bronze', 'raw_preparers') }}
),
renamed as (
    select 
        preparer_id,

        -- Name standardization
        trim(initcap(first_name)) as first_name,
        trim(initcap(last_name)) as last_name,

        -- Full name
        trim(initcap(first_name)) || ' ' || trim(initcap(last_name)) as full_name,

        -- Email cleanup
        lower(trim(email)) as email,
        
        -- Data quality
        case 
            when email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
            then true 
            else false 
        end as has_valid_email,
        
        -- Metadata
        created_at as preparer_created_at,
        current_timestamp as loaded_at
    from source
)

select * from renamed

