{{ config(materialized='view') }}

with source as (
    select * from {{ source('staging', 'customers') }}
),

renamed as (
    select
        Customer_Name as customer_name,
        cast(Age as integer) as age,
        Gender as gender,
        State as state,
        {{ standardize_phone('Contact_Number') }} as contact_number_clean,
        Email as email
    from source
)

select
    *,
    {{ extract_email_domain('email') }} as email_domain,
    {{ derive_age_group('age') }} as age_group
from renamed


