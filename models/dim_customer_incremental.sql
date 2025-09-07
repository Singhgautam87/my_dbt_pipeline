{{ config(
    materialized='incremental',
    unique_key='customer_sk',
    tags=['nightly', 'cdc']
) }}

with source as (
    select * from {{ source('staging', 'customers') }}
),
renamed as (
    select
        Customer_Name as customer_name,
        cast(Age as integer) as age,
        Gender as gender,
        State as state,
        REGEXP_REPLACE(Contact_Number, '[^0-9]', '', 'g') as contact_number_clean,
    Email as email
    from source
),
deduped as (
    select
        *,
        row_number() over (partition by coalesce(email, contact_number_clean) order by customer_name) as rn
    from renamed
),
final_customer as (
    select
        {{ dbt_utils.generate_surrogate_key(['coalesce(email, contact_number_clean)']) }} as customer_sk,
        customer_name,
        age,
        gender,
        state,
        contact_number_clean as standardized_contact_number,
    email
    from deduped
    where rn = 1
)

select * from final_customer
