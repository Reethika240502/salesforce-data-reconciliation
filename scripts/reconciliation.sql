-- reconciliation.sql
-- Example SQL to reconcile Salesforce (staging) vs internal (production) tables.
-- Adjust table/schema names as needed for your environment.

WITH sf AS (
  SELECT
    regexp_replace(account_id, '[^0-9]', '') AS account_id_norm,
    lower(trim(regexp_replace(account_name,'[^a-z0-9 ]',''))) AS account_name_norm,
    cast(annual_revenue AS numeric) AS annual_revenue
  FROM staging.salesforce_accounts
),
internal AS (
  SELECT
    regexp_replace(account_id, '[^0-9]', '') AS account_id_norm,
    lower(trim(regexp_replace(account_name,'[^a-z0-9 ]',''))) AS account_name_norm,
    cast(annual_revenue AS numeric) AS annual_revenue
  FROM production.internal_accounts
),
joined AS (
  SELECT
    coalesce(sf.account_id_norm, internal.account_id_norm) AS account_id_norm,
    sf.account_name_norm AS sf_name,
    internal.account_name_norm AS int_name,
    sf.annual_revenue AS sf_revenue,
    internal.annual_revenue AS int_revenue
  FROM sf
  FULL OUTER JOIN internal
    ON sf.account_id_norm = internal.account_id_norm
)
SELECT
  account_id_norm,
  sf_name,
  int_name,
  sf_revenue,
  int_revenue,
  CASE
    WHEN sf_revenue IS NULL THEN 'MISSING_IN_SF'
    WHEN int_revenue IS NULL THEN 'MISSING_IN_INTERNAL'
    WHEN abs(sf_revenue - int_revenue) > 1 THEN 'REVENUE_MISMATCH'
    WHEN sf_name IS DISTINCT FROM int_name THEN 'NAME_MISMATCH'
    ELSE 'MATCH'
  END AS reconciliation_status
FROM joined
ORDER BY reconciliation_status, account_id_norm;
