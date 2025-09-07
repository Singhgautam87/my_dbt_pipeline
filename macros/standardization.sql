{% macro standardize_phone(phone_text) %}
    REGEXP_REPLACE({{ phone_text }}, '[^0-9]', '', 'g')
{% endmacro %}

{% macro extract_email_domain(email_text) %}
    split_part({{ email_text }}, '@', 2)
{% endmacro %}

{% macro derive_age_group(age_expr) %}
    case when {{ age_expr }} between 18 and 30 then 'young'
         when {{ age_expr }} between 31 and 50 then 'middle_aged'
         when {{ age_expr }} > 50 then 'senior'
         else 'unknown' end
{% endmacro %}



