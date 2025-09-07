{{ config(materialized='table') }}

with base as (
    select * from {{ ref('stg_customers') }}
),

validated as (
    select
        *,
        case
            when email is null or email = '' then 'invalid_email'
            when contact_number_clean is null or contact_number_clean = '' then 'invalid_contact_number'
            when age is null or age < 0 then 'invalid_age'
            else 'valid'
        end as validation_status
    from base
)

select * from validated
