{{ config(materialized='view') }}

select *, current_timestamp as load_time from {{ ref('valid_claim_status') }}
