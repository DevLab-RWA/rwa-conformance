# Incidents

Six cases from 2025 and 2026, picked from the MixBytes article
[The RWA hacks nobody audited](https://mixbytes.io/blog/the-rwa-hacks-nobody-audited-where-tokenized-assets-actually-break).
The facts and amounts here come from the sources linked in each file, and differ from the article where those sources do.

| Case | Date | What failed | Checklist | Visible to rwa-watch 1.3.0 |
| --- | --- | --- | --- | --- |
| [Ostium](ostium.md) | 2026-07-15 | systems that supply signed prices | C11, C12, O2, O7 | no |
| [StablR](stablr.md) | 2026-05-23 | multisig where one signature was enough | C2, C6, C7, O3, O5 | `signer-change` |
| [Zoth](zoth.md) | 2025-03-21 | one account could replace the code | C2, C4, O2, O5 | `upgrade` |
| [CrediX](credix.md) | 2025-08-04 | bridge role given to the address used in the attack | C1, C3, C6, C14, O9 | `role-change` |
| [Stream Finance](stream-finance.md) | 2025-11-04 | loss at an external manager | C10, C13, O10, O11 | only the price gap, if both prices are feeds |
| [Usual USD0++](usual-usd0pp.md) | 2025-01-09 | sudden change of the redemption terms | C10, C18, O14 | only the price gap, if both prices are feeds |

The numbers lead to the [checklist](../checklist.md). *Visible* means that the rule reports the change after it happened,
nothing more. For StablR, Zoth, CrediX and Usual this was tried: `rwa-watch replay` ran over the blocks of the incident. The vault of Zoth
and the role contract of CrediX are not tokens. They can be watched since version 1.1.0, as targets with `type: contract`.
In the first four cases somebody misused a key, a role or an off-chain system. The last two were not attacks.

*On-chain* marks numbers that were read or added up from the chain for this file. Checked on 2026-12-25, the replays for Zoth and CrediX on 2026-12-30.
