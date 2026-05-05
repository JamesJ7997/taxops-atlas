with customers as (
    select c.*,
        o.region_id,
        o.region_name
    from {{ ref('stg_customers') }} c 
    left join {{ ref('dim_offices') }} o on c.zip_code = o.zip_code
)
-- Customer segmentation logic
, segmented as (
    select 
        customer_id,
        first_name,
        last_name,
        full_name,
        email,
        phone_clean as phone,
        zip_code,
        region_id,
        region_name,

        -- Data quality indicator
        has_valid_email,

        -- Customer segmentation: local vs remote based on office zip match 
        -- we'll join to see if their zip matches any office 
        customer_created_at,
        loaded_at

    from customers
)

select * from segmented

