{{ config(materialized='table', tags=['nightly','ci']) }}

with claims as (
    select * from {{ ref('stg_claims') }}
),

ranked as (
    select
        *,
        ntile(10) over (order by claim_amount desc) as claim_percentile
    from claims
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['policy_id','claim_status','cast(claim_amount as text)']) }} as claim_id,
        policy_id,
        claim_status,
        case
            when claim_status = 'Approved' then 1
            when claim_status = 'Rejected' then 0
            when claim_status = 'Not Filed' then -1
            else null
        end as claim_status_num,
        claim_amount,
        sum_insured,
        (claim_amount / nullif(sum_insured, 0)) as claim_ratio,
        case when claim_percentile = 1 then true else false end as high_value_claim,
        case when claim_percentile = 1 then false else true end as low_value_claim
    from ranked
)

select * from final


