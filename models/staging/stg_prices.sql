with source as (
    select * from {{ source('raw', 'raw_prices') }}
),

renamed as (
    select
        security_id,
        price_date,
        close_price,
        currency,
        loaded_at
    from source
    where close_price > 0
)

select * from renamed
