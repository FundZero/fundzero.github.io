# FundZero

Crypto fundraising page with 0% platform fee. Donations go wallet to wallet; the site never holds funds.

Campaigns are submitted from the site (no account needed) and stored in Supabase (`setup.sql`).

Campaigns appear at once. Three community spam flags hide one; to remove one yourself set `rejected` to true in Supabase, Table Editor, `campaigns`.

Never share a private key or seed phrase.
