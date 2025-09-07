# Project Documentation

## dim_customer
Customer dimension with a stable surrogate key, standardized phone and email domain, and age group bucketing.

## fct_claims
Claims fact table with normalized claim status, ratio, and high/low value flags.

{% docs dim_customer__customer_sk %}
Surrogate key for the customer dimension, generated from email or phone.
{% enddocs %}

{% docs fct_claims__claim_ratio %}
Claim amount divided by sum insured. Should be between 0 and a reasonable maximum.
{% enddocs %}


