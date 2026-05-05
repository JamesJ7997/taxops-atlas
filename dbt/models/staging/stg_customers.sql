with source as (
    -- Pull raw data from the bronze source 
    select * from {{ source('bronze', 'raw_customers') }}
),
renamed as (
    select 
      -- Primary key
      customer_id,

      -- Name standardization:  trim whitespace, proper case 
      trim(initcap(first_name)) as first_name,
      trim(initcap(last_name)) as last_name,

      -- full name for convenienct
      trim(initcap(first_name)) || ' ' || trim(initcap(last_name)) as full_name,

      -- Email:   lowercase, trim
      lower(trim(email)) as email,

      -- Phone: basic cleanup (remove non-numeric for consistency)
      regexp_replace(phone, '[^0-9]', '', 'g') as phone_clean,

      -- Geographic data 
      zip_code, 

      -- Data quality flag: is email valid format?
      case
        when email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
        then true 
        else false 
      end as has_valid_email,

      -- Metadata 
      created_at as customer_created_at,
      current_timestamp as loaded_at -- when dbt processed this raw

    from source
)

select * from renamed

