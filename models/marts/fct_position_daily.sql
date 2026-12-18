{{ config(materialized='table') }}

-- Fact: daily position snapshot. Grain: account x security x position_date.
-- Measures valued in local currency, EUR and USD (switchable reporting).

select
    position_key,
    md5(account_id) as account_key,
    md5(security_id) as security_key,
    position_date as date_key,
    account_id,
    security_id,
    position_date,
    quantity,
    currency,
    close_price,
    price_date,
    is_price_carried_forward,
    market_value_local,
    market_value_eur,
    market_value_usd
from {{ ref('int_positions_fx') }}