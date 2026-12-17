-- Daily positions valued in EUR and USD (switchable reporting currency).
-- FX rates are EUR-based: rate = units of currency per 1 EUR
-- (EUR->USD ~1.04, EUR->GBP ~0.83). So converting INTO EUR means
-- dividing by the rate, and converting EUR into USD means multiplying.
-- The FX table covers every business day, so no carry-forward is needed here.

with priced as (

    select * from {{ ref('int_positions_priced') }}

),

fx_by_date as (

    select
        rate_date,
        max(case when to_currency = 'USD' then rate end) as eur_usd_rate,
        max(case when to_currency = 'GBP' then rate end) as eur_gbp_rate
    from {{ ref('stg_fx_rates') }}
    where from_currency = 'EUR'
    group by rate_date

),

converted as (

    select
        priced.position_key,
        priced.account_id,
        priced.security_id,
        priced.position_date,
        priced.quantity,
        priced.currency,
        priced.price_date,
        priced.close_price,
        priced.is_price_carried_forward,
        priced.market_value_local,
        fx.eur_usd_rate,
        fx.eur_gbp_rate,
        priced.market_value_local / case priced.currency
            when 'EUR' then 1
            when 'USD' then fx.eur_usd_rate
            when 'GBP' then fx.eur_gbp_rate
        end as market_value_eur
    from priced
    inner join fx_by_date as fx
        on fx.rate_date = priced.position_date

)

select
    position_key,
    account_id,
    security_id,
    position_date,
    quantity,
    currency,
    price_date,
    close_price,
    is_price_carried_forward,
    market_value_local,
    eur_usd_rate,
    eur_gbp_rate,
    market_value_eur,
    market_value_eur * eur_usd_rate as market_value_usd
from converted