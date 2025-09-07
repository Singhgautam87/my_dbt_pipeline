{{ config(
    materialized='incremental',
    unique_key='claim_id',
    tags=['nightly', 'cdc']
) }}

with source as (
    select * from {{ ref('clean_claims') }}
),

transformed as (
    select
        md5(coalesce(cast(policy_id as text),'') || '|' || coalesce(claim_status,'') || '|' || coalesce(cast(claim_amount as text),'')) as claim_id,
        policy_id,
        claim_status,
        claim_amount,
        sum_insured,
        (claim_amount / nullif(sum_insured, 0)) as claim_ratio,
    case when claim_amount > 100000 then 'High' else 'Normal' end as claim_value_category
    from source
)

select * from transformed
