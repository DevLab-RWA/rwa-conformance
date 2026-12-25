# Ostium, July 15, 2026

Perpetual futures on real-world assets, Arbitrum.

**What happened.** The attacker submitted price reports for BTC-USD with valid signatures and false prices, opened positions
at about $5,000 and closed them at about $60,000 in the same transaction. The public liquidity vault paid the profit in
eight transactions within six minutes
([Rekt](https://rekt.news/ostium-rekt), [QuillAudits](https://www.quillaudits.com/blog/hack-analysis/ostium-price-report-signer-compromise),
[main transaction](https://arbiscan.io/tx/0x359f8c05b86a4409d60cfba02084334313fd94b19f74a294fb7fc4ea7d4870e0)).

**Amount.** 23,752,746 USDC, according to [Ostium](https://x.com/Ostium/status/2078640436688941194). Early estimates during the
attack said about [$18 million](https://x.com/blockaid_/status/2077405527428989363).

**Root cause.** According to Ostium, the off-chain systems that supply prices were compromised, and there is no evidence of a flaw in the contracts
or of a compromised multisig ([The Block on the post-mortem](https://www.theblock.co/news/ecosystems/2026-07-30-ostium-post-mortem-exploit-410122)).
How the attacker got in was not made public.

**Checklist.** C11: a price is compared with a second source or a range. C12: reports from the future or out of order are
refused. O2 and O7: where the key that signs prices lives, and who signs.

**rwa-watch.** No rule sees this. The prices came in signed reports inside the transactions, not from a feed that the
`oracle-stale` and `oracle-deviation` rules can read.
