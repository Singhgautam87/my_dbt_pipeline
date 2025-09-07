{% macro insert_failed_claims() %}
    {% set query %}
        INSERT INTO soda_validation_results (check_name, failed_condition, row_data, validation_status)
        SELECT 
            'Claim Amount > 0', 
            'Claim_Amount <= 0', 
            row_to_json(t), 
            'FAILED'
        FROM {{ ref('claims_transformation56') }} t
        WHERE Claim_Amount <= 0
    {% endset %}

    {% do run_query(query) %}
    {{ log("Inserted failed claims into soda_validation_results", info=True) }}
{% endmacro %}

