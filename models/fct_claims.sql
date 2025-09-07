{{ config(enabled=false, materialized='table') }}

{{ config(enabled=false, materialized='table') }}
WITH claims_data AS (
    SELECT 
        Policy_ID, 
        Claim_Status, 
        ROUND(Claim_Amount, 2) AS Claim_Amount,
        Sum_Insured
    FROM {{ source('staging', 'claims_policy') }}
),

categorized_status AS (
    SELECT 
        *, 
        CASE 
            WHEN Claim_Status = 'Approved' THEN 1
            WHEN Claim_Status = 'Rejected' THEN 0
            WHEN Claim_Status = 'Not Filed' THEN -1
            ELSE NULL
        END AS Claim_Status_Num
    FROM claims_data 
),

high_value_claims AS (
    SELECT 
        *, 
        NTILE(10) OVER (ORDER BY Claim_Amount DESC) AS claim_percentile
    FROM categorized_status
),

final_transformed_data AS (
    SELECT 
        MD5(
          COALESCE(CAST(Policy_ID AS TEXT),'') || '|' ||
          COALESCE(Claim_Status,'') || '|' ||
          COALESCE(CAST(Claim_Amount AS TEXT),'')
        ) AS claim_id,
        Policy_ID, 
        Claim_Status, 
        Claim_Status_Num, 
        Claim_Amount, 
        Sum_Insured, 
        (Claim_Amount / NULLIF(Sum_Insured, 0)) AS claim_ratio,
        CASE 
            WHEN claim_percentile = 1 THEN TRUE 
            ELSE FALSE 
        END AS High_Value_Claim,
        CASE 
            WHEN claim_percentile = 1 THEN FALSE 
            ELSE TRUE
        END AS Low_Value_Claim
    FROM high_value_claims
)

SELECT * FROM final_transformed_data


