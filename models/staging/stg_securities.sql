with source as (
    select * from {{ source('raw', 'raw_securities') }}
),

renamed as (
    select
        security_id,
        ticker,
        security_name,
        asset_class,
        sector,
        listing_currency,
        country,
        is_active,
        loaded_at
    from source
)

select * from renamed