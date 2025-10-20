"""data_cleaning.py
Simple sample script to load sample CSVs, normalize keys, and produce
a joined reconciliation CSV for downstream analysis.
Run: python3 scripts/data_cleaning.py
"""
import pandas as pd
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sf = pd.read_csv(ROOT / "data" / "salesforce_accounts.csv", dtype=str)
intg = pd.read_csv(ROOT / "data" / "internal_accounts.csv", dtype=str)

# Normalize account_id formats (strip prefixes)
sf['account_id_norm'] = sf['account_id'].str.replace(r'[^0-9]', '', regex=True)
intg['account_id_norm'] = intg['account_id'].str.replace(r'[^0-9]', '', regex=True)

# Standardize company names (simple lowercase + strip)
sf['account_name_norm'] = sf['account_name'].str.lower().str.replace(r'[^a-z0-9 ]','', regex=True).str.strip()
intg['account_name_norm'] = intg['account_name'].str.lower().str.replace(r'[^a-z0-9 ]','', regex=True).str.strip()

# Try to join by normalized id first, then fallback to name (left join)
joined = sf.merge(intg, left_on='account_id_norm', right_on='account_id_norm', how='outer', suffixes=('_sf','_int'))

# Compute simple reconciliation flags
joined['revenue_match'] = joined['annual_revenue_sf'] == joined['annual_revenue_int']
joined['name_match'] = joined['account_name_norm_sf'] == joined['account_name_norm_int']

# Fill NaNs for clarity
joined = joined.fillna('MISSING')

# Output reconciliation CSV
out_path = ROOT / 'data' / 'reconciliation_output.csv'
joined.to_csv(out_path, index=False)
print(f"Reconciliation file written to: {out_path}")
