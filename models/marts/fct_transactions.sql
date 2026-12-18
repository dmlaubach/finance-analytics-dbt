{{ config(materialized='table') }}

-- Fact: trades. Grain: one row per transaction.
-- Signed quantity: buys positive, sells negative, so the fact sums to positions.

select
    transaction_id,
    md5(account_id) as account_key,
    md5(security_id) as security_key,
    trade_date as date_key,
    account_id,
    security_id,
    trade_date,
    settlement_date,
    side,
    case when side = 'SELL' then -quantity else quantity end as signed_quantity,
    quantity,
    price,
    currency,
    gross_amount,
    commission
from {{ ref('stg_transactions') }}