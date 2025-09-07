{{ config(materialized='view') }}

with source as (
    select * from {{ source('staging', 'claims_policy') }}
),

renamed as (
    select
        Policy_ID as policy_id,
        case
            when lower(trim(Claim_Status)) = 'approved' then 'Approved'
            when lower(trim(Claim_Status)) = 'rejected' then 'Rejected'
            when lower(trim(Claim_Status)) in ('not filed','not_filed','not-filed','notfiled','n/a','na','none') then 'Not Filed'
            else 'Not Filed'
        end as claim_status,
        round(Claim_Amount, 2) as claim_amount,
        Sum_Insured as sum_insured
    from source
)

select * from renamed


