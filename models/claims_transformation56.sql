{{ config(materialized='table', enabled=false) }}
WITH claims_data AS (
    SELECT 
        Policy_ID, 
        Claim_Status, 
        ROUND(Claim_Amount, 2) AS Claim_Amount,  -- Round to 2 decimal places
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
    FROM  claims_data 
),

high_value_claims AS (
    SELECT 
        *, 
        NTILE(10) OVER (ORDER BY Claim_Amount DESC) AS claim_percentile
    FROM categorized_status
),

final_transformed_data AS (
    SELECT 
        Policy_ID, 
        Claim_Status, 
        Claim_Status_Num, 
        Claim_Amount, 
        Sum_Insured, 
        (Claim_Amount / NULLIF(Sum_Insured, 0)) AS claim_ratio, -- Prevent division by zero
        CASE 
            WHEN claim_percentile = 1 THEN TRUE 
            ELSE FALSE 
        END AS High_Value_Claim,  -- Top 10% of claims
        CASE 
            WHEN claim_percentile = 1 THEN FALSE 
            ELSE TRUE
        END AS Low_Value_Claim
    FROM high_value_claims
)
 select *from  final_transformed_data

 
