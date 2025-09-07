{{ config(materialized='incremental', unique_key='claim_status') }}

with source as (
    select * from {{ ref('stg_valid_claim_status') }}
    {% if is_incremental() %}
        where load_time > (select coalesce(max(load_time), '1900-01-01') from {{ this }})
    {% endif %}
)

select * from source
