-- Singular test: the latest position quantity for every account/security
-- must equal the signed sum of all its transactions. Combinations that were
-- fully sold have no position rows, so both sides are coalesced to 0.
-- This test returns rows only when reconciliation breaks (dbt test fails).

with transaction_totals as (

    select
        account_id,
        security_id,
        sum(case when side = 'BUY' then quantity else -quantity end) as expected_quantity
    from {{ ref('stg_transactions') }}
    group by account_id, security_id

),

latest_positions as (

    select account_id, security_id, quantity as actual_quantity
    from {{ ref('int_daily_positions') }}
    where position_date = (
        select max(position_date) from {{ ref('int_daily_positions') }}
    )

)

select
    coalesce(totals.account_id, latest.account_id) as account_id,
    coalesce(totals.security_id, latest.security_id) as security_id,
    coalesce(totals.expected_quantity, 0) as expected_quantity,
    coalesce(latest.actual_quantity, 0) as actual_quantity
from transaction_totals as totals
full outer join latest_positions as latest
    on latest.account_id = totals.account_id
    and latest.security_id = totals.security_id
where coalesce(totals.expected_quantity, 0) <> coalesce(latest.actual_quantity, 0)