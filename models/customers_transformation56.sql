 {{ config(materialized='table', enabled=false) }}
WITH standardized_customers AS (
    SELECT 
        Customer_Name,
        Age,
        Gender,
        State,
        -- Remove special characters from Contact_Number and enforce a numeric format
        REGEXP_REPLACE(Contact_Number, '[^0-9]', '', 'g') AS standardized_contact_number,
        Email,
        -- Extract domain from Email
        SPLIT_PART(Email, '@', 2) AS email_domain,
        
        -- Categorize Age Groups
        CASE 
            WHEN Age BETWEEN 18 AND 30 THEN 'Young'
            WHEN Age BETWEEN 31 AND 50 THEN 'Middle-aged'
            WHEN Age > 50 THEN 'Senior'
            ELSE 'Unknown'
        END AS age_group,

        -- Encode Gender
        CASE 
            WHEN LOWER(Gender) = 'male' THEN 0
            WHEN LOWER(Gender) = 'female' THEN 1
            ELSE 2
        END AS gender_encoded
    FROM  {{ source('staging', 'customers') }}
),

duplicate_customers AS (
    SELECT 
        Email, 
        standardized_contact_number, 
        COUNT(*) AS duplicate_count
    FROM  standardized_customers 
    GROUP BY Email, standardized_contact_number
    HAVING COUNT(*) > 1
)

SELECT 
    sc.*,
    COALESCE(dc.duplicate_count, 0) AS is_duplicate
FROM standardized_customers sc
LEFT JOIN duplicate_customers dc 
ON sc.Email = dc.Email OR sc.standardized_contact_number = dc.standardized_contact_number

 
