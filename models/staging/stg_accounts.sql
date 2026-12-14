with source as (
    select * from {{ source('raw', 'raw_accounts') }}
),

renamed as (
    select
        account_id,
        account_name,
        account_type,
        base_currency,
        inception_date,
        loaded_at
    from source
)

select * from renamed