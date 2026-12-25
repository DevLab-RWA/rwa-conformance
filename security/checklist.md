# Security checklist for RWA contracts

Two lists: what to look at in the contracts and what to look at in the way they are run. The templates in this directory
test a part of the first list. The last column names the [rwa-watch](https://github.com/DevLab-RWA/rwa-watch) rule that
sees a later change; a dash means that no rule covers it.

The rules `supply-attestation`, `redemption-sla` and `auditor-change` work only for tokens of the
[DevLab RWA Platform](https://github.com/DevLab-RWA/rwa-platform-evm). `oracle-stale`, `oracle-deviation` and
`supply-reserve` need contracts that answer like Chainlink feeds. `redemption-sla` sees late requests, not missing money.

An answer is worth something only with evidence: a transaction, a storage value, a test or a document with a date.

## Contracts

| # | Check | Evidence | Rule |
| --- | --- | --- | --- |
| C1 | Every privileged function has a known holder: mint, burn, freeze, forced transfer, pause, upgrade, price, allowlist | List of roles and holders read from the chain; [AccessAttacks](adversarial/AccessAttacks.sol) for the steps of the token | `role-change`, `upgrade` |
| C2 | No single ordinary account can mint, upgrade or give out roles | Type of each holder, threshold and owners of each multisig | `role-change`, `signer-change` |
| C3 | Roles used for deployment or tests are gone, and no unknown address holds a role | History of role events compared with the current holders | `role-change` |
| C4 | Upgradeable contracts are named as such, with the admin, the delay and a notice to holders | Implementation and admin slots, delay of the timelock | `upgrade`, `signer-change` |
| C5 | An implementation behind a proxy cannot be initialized by a stranger | A test that calls the initializer on both addresses | - |
| C6 | Minting is tied to the asset or collateral on the chain, not only to the caller's role | [SupplyRules](invariants/SupplyRules.sol), [MintAttacks](adversarial/MintAttacks.sol) | `supply-attestation`, `supply-reserve` |
| C7 | Mint, bridge and redemption have limits per operation and per period | Limits in the code and their current values | - |
| C8 | A price that is too old stops the operation, and the limit suits the asset | A test with an old update time | `oracle-stale` |
| C9 | Weekends and holidays: it is defined which price is used when the market is closed | A test with a Saturday timestamp; the calendar in the documents | `oracle-stale` |
| C10 | No price is hardcoded; if one is fixed on purpose, holders and integrators are told, and there is a way to change it | Search for constants in the price path, including lending markets that accept the token | `oracle-deviation` |
| C11 | A price is checked against a second source or a permitted range before use | A test with a price of zero, a tenth and ten times the normal one | `oracle-deviation` |
| C12 | A signed price or report carries a time, and the contract refuses one from the future or out of order | A test with reports of different times in one transaction | - |
| C13 | Collateral is valued at what it can be sold for, not only at an accounting value | Price source of each collateral and the depth of its market | `oracle-deviation` |
| C14 | A bridge mints only against a message that the other side really sent, once | Tests with a forged and a repeated message | `role-change` for a new minter |
| C15 | Supply on all chains together matches the backing | Sum over the chains at the same time | - |
| C16 | Redemption rounds in favour of the fund, and splitting a request brings no gain | [RedemptionRules](invariants/RedemptionRules.sol), a test with very small amounts | - |
| C17 | Redemption uses a price that nobody knew at the time of the request | [RedemptionRules](invariants/RedemptionRules.sol) | - |
| C18 | Terms of redemption can change only with notice, and holders can leave before the change | Functions that change fees, floors, queues or the pause | `upgrade`, `enforcement` for a pause |
| C19 | A signature covers amount, recipient, number, end date, chain and contract, and works once | [MintAttacks](adversarial/MintAttacks.sol) for all of them but the recipient | - |
| C20 | Signatures of contracts are checked through ERC-1271, and an empty or malformed one is refused | A test with a contract as signer; [MintAttacks](adversarial/MintAttacks.sol) for an empty one | - |
| C21 | One blocked recipient does not stop the payments of others or lose the claim | [PayoutAttacks](adversarial/PayoutAttacks.sol) | - |
| C22 | A callback from a currency or token cannot collect twice | [PayoutAttacks](adversarial/PayoutAttacks.sol) | - |
| C23 | Every payment is funded before it is promised, and the money of open requests is kept apart | [IncomeRules](invariants/IncomeRules.sol), [RedemptionRules](invariants/RedemptionRules.sol) | `redemption-sla` |
| C24 | Freeze, admission and pause cover every path: transfer, transferFrom, mint, burn and forced transfer | [TransferRules](invariants/TransferRules.sol) for transfer and transferFrom, the [scenarios](../src/scenarios/Scenarios.sol) for the others | - |

## Operation

| # | Check | Evidence | Rule |
| --- | --- | --- | --- |
| O1 | It is written down where each key lives, who can use it and who can replace it | Key register with dates | `role-change` |
| O2 | Keys that can mint, upgrade or change prices are in hardware or a signing service, not on a server or a laptop | Policy of the signing service | - |
| O3 | The threshold of each multisig is above one, and one lost device or person cannot move funds | Threshold and owners read from the chain | `signer-change` |
| O4 | Signers of one multisig do not share a device, an employer's admin or a backup | Statement of the signers | - |
| O5 | Changes of owners, threshold, roles and implementation go through a delay, and somebody watches the queue | Delay read from the chain; who gets the alert | `role-change`, `signer-change`, `upgrade` |
| O6 | Signers read what they sign: the call is decoded on a second device before the signature | Written procedure, a record of the last signing | - |
| O7 | It is known who signs each value that goes on the chain: price, reserve, attestation, report | Name, key, frequency and limit for each value | `auditor-change` |
| O8 | The signer of a value is not the one who gains from it, or a second party confirms it | Contracts with the auditor, administrator or price provider | `auditor-change` |
| O9 | A role is granted only after a check of its receiver, and somebody confirms each grant afterwards | Record of the last grants | `role-change` |
| O10 | External managers have limits, report positions and can be checked without their help | Mandate, addresses of the positions, date of the last check | `supply-reserve`, if the feed reports the loss |
| O11 | Borrowing against own tokens and circular positions are disclosed | List of positions with counterparties | `disclosure-change` |
| O12 | There is a plan for an incident: who pauses, who can be reached at night, what is published and when | The plan and the date of the last drill | - |
| O13 | The pause was tried on a test network by the people on duty, and it covers minting and bridges | Date and transaction of the drill | `enforcement`, if the test token is watched |
| O14 | Partners that accept the token know whom to call and how to stop using it | Contact list of exchanges, bridges and lending markets | - |
