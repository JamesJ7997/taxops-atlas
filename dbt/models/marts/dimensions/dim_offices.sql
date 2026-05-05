with offices as (
    select * from {{ ref('stg_offices') }}
)
, final as (
    select 
        office_id,
        office_name,
        zip_code,

        -- Geographic hiearchy
        entity_id,
        entity_name,
        region_id,
        region_name,

        -- Drilldown path for executive reporting
        hierarchy_path,

        --Geographic level indicators for filtering 
        region_name as region,
        entity_name as entity,
        office_name as office,

        loaded_at
    from offices
)
select * from final