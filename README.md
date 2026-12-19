# FundZero

Crypto fundraising page with 0% platform fee. Donations go wallet to wallet; the site never holds funds.

To list a project, open a "New campaign" issue, or a pull request that adds an entry to `projects.json`:

```json
{
  "title": { "en": "", "es": "" },
  "story": { "en": "", "es": "" },
  "wallets": [{ "network": "Solana", "asset": "SOL or USDC", "address": "" }],
  "link": ""
}
```

Listing costs 0.0001 SOL (spam filter, non-refundable). Donations have no platform fee. Every entry is reviewed before it is merged. Never share a private key or seed phrase.
