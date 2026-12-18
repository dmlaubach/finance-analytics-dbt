{{ config(materialized='table') }}

select
    md5(security_id) as security_key,
    security_id,
    ticker,
    security_name,
    asset_class,
    sector,
    listing_currency,
    country,
    is_active
from {{ ref('stg_securities') }}