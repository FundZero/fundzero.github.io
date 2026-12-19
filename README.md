# FundZero

Crypto fundraising page with 0% platform fee. Donations go wallet to wallet; the site never holds funds.

Campaigns are submitted from the site (no account needed) and stored in Supabase (`setup.sql`).

To approve one: read it, then set `approved` to true in Supabase, Table Editor, `campaigns`. To reject one, set `rejected` to true so the public counters stay honest.

Never share a private key or seed phrase.
