with offices as (
    select * from {{ source('bronze', 'raw_offices') }}
),
entities as (
    select * from {{ source('bronze', 'raw_entities') }}
),
regions as (
    select * from {{ source('bronze', 'raw_regions') }}
),
joined as (
    select 
        -- Office info
        o.office_id,
        o.office_name,
        o.zip_code,

        -- Entity Info
        e.entity_id,
        e.entity_name,

        -- Region Info
        r.region_id,
        r.region_name,

        -- Full hiearchy path for drilldowns 
        r.region_name || ' > ' || e.entity_name || ' > ' || o.office_name as hierarchy_path,

        -- Metadata
        current_timestamp as loaded_at

    from offices o
    left join entities e on o.entity_id = e.entity_id
    left join regions r on e.region_id = r.region_id
)

select * from joined