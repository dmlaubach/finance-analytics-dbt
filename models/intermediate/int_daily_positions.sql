-- Daily positions derived from transactions.
-- Grain: one row per account x security x business day, only while held (quantity <> 0).
-- There is no raw positions table: quantity is the running sum of signed trades
-- (buy +, sell -), so positions reconcile to transactions by construction.

with daily_trades as (

    select
        account_id,
        security_id,
        trade_date,
        sum(case when side = 'BUY' then quantity else -quantity end) as net_quantity
    from {{ ref('stg_transactions') }}
    group by account_id, security_id, trade_date

),

held_combinations as (

    select
        account_id,
        security_id,
        min(trade_date) as first_trade_date
    from daily_trades
    group by account_id, security_id

),

-- The FX table has a row for every business day, so its distinct dates
-- are our business-day calendar.
business_days as (

    select distinct rate_date as position_date
    from {{ ref('stg_fx_rates') }}

),

position_days as (

    select
        held.account_id,
        held.security_id,
        days.position_date,
        coalesce(trades.net_quantity, 0) as net_quantity
    from held_combinations as held
    inner join business_days as days
        on days.position_date >= held.first_trade_date
    left join daily_trades as trades
        on trades.account_id = held.account_id
        and trades.security_id = held.security_id
        and trades.trade_date = days.position_date

),

running_positions as (

    select
        account_id,
        security_id,
        position_date,
        sum(net_quantity) over (
            partition by account_id, security_id
            order by position_date
            rows between unbounded preceding and current row
        ) as quantity
    from position_days

)

select
    account_id || '|' || security_id || '|' || position_date::varchar as position_key,
    account_id,
    security_id,
    position_date,
    quantity
from running_positions
where quantity <> 0