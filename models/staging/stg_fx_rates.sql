with source as (
    select * from {{ source('raw', 'raw_fx_rates') }}
),

renamed as (
    select
        rate_date,
        from_currency,
        to_currency,
        rate,
        loaded_at
    from source
    where rate > 0
)

select * from renamed
