{{ config(materialized='table') }}

with source as (
    select * from {{ source('staging', 'customers') }}
),

cleaned as (
    select
        Customer_Name as customer_name,
        cast(Age as integer) as age,
        Gender as gender,
        State as state,
        REGEXP_REPLACE(Contact_Number, '[^0-9]', '', 'g') as standardized_contact_number,
        Email as email,
        SPLIT_PART(Email, '@', 2) as email_domain,
        case
            when Age between 18 and 30 then 'Young'
            when Age between 31 and 50 then 'Middle-aged'
            when Age > 50 then 'Senior'
            else 'Unknown'
        end as age_group
    from source
)

select * from cleaned
