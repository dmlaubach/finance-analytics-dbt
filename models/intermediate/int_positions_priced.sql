-- Daily positions valued in the security's listing currency.
-- Prices have deliberate missing days (~0.4%), and the delisted security
-- (SEC0008) has no prices after 2026-06-30. We carry the last available
-- price forward and flag it, rather than leaving market value null:
-- is_price_carried_forward = true, with price_date showing how stale it is.
-- The carry-forward happens on a security x business-day price calendar
-- first, so a position opened on a missing-price day still gets the
-- previous close instead of null.

with business_days as (

    select distinct rate_date as calendar_date
    from {{ ref('stg_fx_rates') }}

),

price_calendar as (

    select
        securities.security_id,
        securities.listing_currency as currency,
        days.calendar_date,
        prices.price_date as quoted_price_date,
        prices.close_price as quoted_close_price
    from {{ ref('stg_securities') }} as securities
    cross join business_days as days
    left join {{ ref('stg_prices') }} as prices
        on prices.security_id = securities.security_id
        and prices.price_date = days.calendar_date

),

daily_prices as (

    select
        security_id,
        currency,
        calendar_date,
        last_value(quoted_price_date ignore nulls) over (
            partition by security_id
            order by calendar_date
            rows between unbounded preceding and current row
        ) as price_date,
        last_value(quoted_close_price ignore nulls) over (
            partition by security_id
            order by calendar_date
            rows between unbounded preceding and current row
        ) as close_price
    from price_calendar

)

select
    positions.position_key,
    positions.account_id,
    positions.security_id,
    positions.position_date,
    positions.quantity,
    daily_prices.currency,
    daily_prices.price_date,
    daily_prices.close_price,
    daily_prices.price_date < positions.position_date as is_price_carried_forward,
    positions.quantity * daily_prices.close_price as market_value_local
from {{ ref('int_daily_positions') }} as positions
inner join daily_prices
    on daily_prices.security_id = positions.security_id
    and daily_prices.calendar_date = positions.position_date