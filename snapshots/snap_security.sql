{% snapshot snap_security %}

{{
    config(
        target_schema='snapshots',
        unique_key='security_id',
        strategy='check',
        check_cols=['security_name', 'asset_class', 'sector', 'listing_currency', 'country', 'is_active'],
    )
}}

select * from {{ ref('stg_securities') }}

{% endsnapshot %}