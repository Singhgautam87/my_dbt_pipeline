{{ config(materialized='table', enabled=false) }}

WITH validation AS (
    SELECT 
        *,
        NOW() AS validation_timestamp,
        CASE 
            WHEN Claim_Amount <= 0 THEN 'Failed'
            WHEN Policy_ID IS NULL THEN 'Failed'
            WHEN Claim_Status IS NULL THEN 'Failed'
            WHEN Policy_ID IN (SELECT Policy_ID FROM claims_transformation56 GROUP BY Policy_ID HAVING COUNT(*) > 1) 
                THEN 'Failed'
            WHEN Claim_Amount > (SELECT percentile_cont(0.90) WITHIN GROUP (ORDER BY Claim_Amount) FROM claims_transformation56) 
                THEN 'Failed'
            WHEN Claim_Amount / NULLIF(Sum_Insured, 0) NOT BETWEEN 0 AND 1 
                THEN 'Failed'
            ELSE 'Passed'
        END AS validation_status
    FROM claims_transformation56
)

SELECT 
    Policy_ID, 
    Claim_Status, 
    Claim_Amount, 
    Sum_Insured, 
    'Passed' AS validation_status,
    validation_timestamp
FROM validation
WHERE validation_status = 'Passed'

