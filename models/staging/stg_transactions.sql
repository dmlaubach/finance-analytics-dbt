with source as (
    select * from {{ source('raw', 'raw_transactions') }}
),

renamed as (
    select
        transaction_id,
        account_id,
        security_id,
        trade_date,
        settlement_date,
        side,
        quantity,
        price,
        currency,
        commission,
        quantity * price as gross_amount,
        loaded_at
    from source
)

select * from renamed