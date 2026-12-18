-- Dimension: one row per calendar day across the dataset range.
-- Generated, not sourced: a reporting calendar includes empty days.
-- is_business_day derives from the FX calendar (markets-open days).

{{ config(materialized='table') }}

with calendar as (

    select
        dateadd(day, seq4(), '2025-01-01'::date) as calendar_date
    from table(generator(rowcount => 800))

),

business_days as (

    select distinct rate_date
    from {{ ref('stg_fx_rates') }}

)

select
    calendar.calendar_date as date_key,
    calendar.calendar_date,
    year(calendar.calendar_date) as year,
    quarter(calendar.calendar_date) as quarter,
    month(calendar.calendar_date) as month,
    monthname(calendar.calendar_date) as month_name,
    dayname(calendar.calendar_date) as day_of_week,
    dayofweekiso(calendar.calendar_date) in (6, 7) as is_weekend,
    business_days.rate_date is not null as is_business_day
from calendar
left join business_days
    on business_days.rate_date = calendar.calendar_date
where calendar.calendar_date <= '2026-12-31'