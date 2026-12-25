# Usual USD0++, January 9, 2025

Locked version of the stablecoin USD0, Ethereum. This was a change of terms by the issuer, not a hack.

**What happened.** Just before the change holders could redeem USD0++ almost one to one before the end of its term. Usual
[says](https://usual.money/blog/a-new-dawn-for-usd0-road-to-parity) that this was briefly available in the listing phase and
not possible before November 2024. On January 9 it
[lowered the price](https://etherscan.io/tx/0x20f4d49a648a36dce67f65987be1bd995e80c2a837101968e8148d6e835b42ba) from 0.9995 to 0.87 USD0 (on-chain). The
market price fell to between $0.89 and $0.92
([Cointelegraph](https://cointelegraph.com/news/usd0-stablecoin-depeg-revenue-switch), [The Block](https://www.theblock.co/news/defi/2025-01-10-usual-money-protocol-update-333995)).
A lending market that valued USD0++ at a fixed $1 [ran out of money to withdraw](https://leviathannews.substack.com/p/collateral-damage-usd0-depeg-leaves).

**Amount.** Nothing was stolen. No reliable total of the holders' losses was found.

**Root cause.** A decision of the issuer that many holders did not expect, and integrations that had fixed the price. Usual
[wrote later](https://usual.money/blog/a-new-dawn-for-usd0-road-to-parity) that its communication may not have been clear enough.

**Afterwards.** Usual offered an [early exit](https://usual.money/blog/usd0-upgrade-early-unstaking-vaults-liquidity) at one to one in
exchange for USUAL tokens. The token is now called bUSD0, and its redemption price is
[0.92](https://docs.usual.money/start-here/faq).

**Checklist.** C18: notice before the terms of redemption change. C10: no fixed price in lending markets. O14: partners know how
to react.

**rwa-watch.** The change of the redemption price is not visible to any rule; a replay over its block reports nothing. The
gap between a fixed price and the market is visible to `oracle-deviation` only if both prices come from contracts
that answer like Chainlink feeds.
