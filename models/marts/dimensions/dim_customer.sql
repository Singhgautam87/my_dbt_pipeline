{{ config(materialized='table', tags=['nightly']) }}

{{ config(enabled=false, materialized='table', tags=['nightly']) }}
with base as (
    select * from {{ ref('stg_customers') }}
),

deduped as (
    select
        *,
        row_number() over (partition by coalesce(email, contact_number_clean) order by customer_name) as rn
    from base
)

select
    {{ dbt_utils.generate_surrogate_key(['coalesce(email, contact_number_clean)']) }} as customer_sk,
    customer_name,
    age,
    age_group,
    gender,
    state,
    contact_number_clean as standardized_contact_number,
    email,
    email_domain
from deduped
where rn = 1


