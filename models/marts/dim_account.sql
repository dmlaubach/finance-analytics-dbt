
{{ config(materialized='table') }}

-- Dimension: one row per account.

select
    md5(account_id) as account_key,
    account_id,
    account_name,
    account_type,
    base_currency,
    inception_date
from {{ ref('stg_accounts') }}