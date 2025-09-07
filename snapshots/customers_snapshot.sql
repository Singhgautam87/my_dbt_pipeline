{% snapshot customers_snapshot %}

{%- set unique_key -%}
  {{ dbt_utils.generate_surrogate_key(['coalesce(email, contact_number_clean)']) }}
{%- endset -%}

{{
  config(
    target_schema='snapshots',
    unique_key=unique_key,
    strategy='check',
    check_cols=['customer_name','age','gender','state','contact_number_clean']
  )
}}

select * from {{ ref('stg_customers') }}

{% endsnapshot %}


