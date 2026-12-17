--purpose: Exact rates (0.10, 0.12, 0.15, 0.18) are business pricing and could easily change. The real invariant is that a commission is a fraction between 0 and 1.
--output: catches actual errors, such as 15 entered instead of 0.15, or a negative rate, while allowing any new rate.

SELECT vendor_id, commission_rate
FROM {{ ref('stg_cashless__vendors') }}
WHERE commission_rate < 0
   OR commission_rate > 1