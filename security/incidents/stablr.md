# StablR, May 23-24, 2026

Stablecoins EURR and USDR, Ethereum.

**What happened.** Each token was controlled by a multisig with two owners where one signature was enough. Transactions
from one owner's address added a new owner, removed the old ones, and tokens were minted with no payment behind them
([first change of owners](https://etherscan.io/tx/0x5b5825ca36f4cdad02b1c777df63115e63010de77de71dba0ac60160c18100de),
[first USDR mint](https://etherscan.io/tx/0xa7209051302ad08590af257c9252b80298a857cf8ee4a3d9779eb0f6520b24ed),
[Bitrace](https://blog.bitrace.io/stablr-governance-crisis-how-attackers-hijacked-eurr-and-usdr/)). Both tokens lost their peg, and
StablR [stopped minting and redemption](https://www.stablr.com/insights/stablr-discloses-cybersecurity-incident-affecting-usdr-and-eurr-token-operations).

**Amount.** Minted without backing: 16.76 million USDR and 9.11 million EURR (on-chain). The attacker also burned
2.43 million USDR and 2.70 million EURR (on-chain). StablR then counted 14.33 million USDR and 6.41 million EURR
[still in circulation](https://stablr.com/insights/notification-update-25-08-2026). The often quoted
[$13.5 million](https://www.theblock.co/post/402429/stablrs-eurr-and-usdr-depeg-after-attacker-mints-13-5-million-in-unbacked-tokens-through-multisig-exploit)
is an early count of the minted tokens. The attacker got much less by selling them; Blockaid's first estimate was
[$2.8 million](https://x.com/blockaid_/status/2058372418557595890).

**Root cause.** StablR [confirms](https://stablr.com/insights/notification-update-25-08-2026) that an unauthorised party got access to
a part of its infrastructure. Blockaid attributes the attack to a compromised key; StablR has not said how the owner's
address came to be used. The threshold of one is visible on the chain: `required()` of both wallets returned 1 before the
attack.

**Afterwards.** In November 2026 StablR's shareholders
[applied to a court in Malta](https://www.stablr.com/insights/notification-update-06-11-2026) for the dissolution and
winding-up of the company. On December 17 redemption was [still suspended](https://www.stablr.com/insights/notification-update-17-12-2026).

**Checklist.** C2 and O3: a threshold above one. O5: a delay for changes of owners. C6 and C7: minting tied to the reserve and
limited per period.

**rwa-watch.** The change of owners is visible to `signer-change`. A replay from block 25161300 for USDR and
25161200 for EURR, in steps of 100, reports it at block 25161400 for both tokens. A threshold of one is not a change, so no rule reports it;
[rwa-inspect](https://github.com/DevLab-RWA/rwa-inspect) shows it in its report.
