{{ config(materialized='table') }}

with base as (
    select * from {{ ref('stg_claims') }}
),

validated as (
    select
        *,
        case
            when policy_id is null then 'invalid_policy_id'
            when claim_status not in ('Approved', 'Rejected', 'Not Filed') then 'invalid_claim_status'
            when claim_amount is null or claim_amount < 0 then 'invalid_claim_amount'
            when sum_insured is null or sum_insured <= 0 then 'invalid_sum_insured'
            else 'valid'
        end as validation_status
    from base
)

select * from validated
