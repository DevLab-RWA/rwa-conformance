<!-- Built by tools/report from the output of forge test. Do not edit. -->

# Capabilities

| # | Scenario | Action | ERC-20 with an allowlist | ERC-1400, UniversalToken | ERC-3643, T-REX | ERC-7943, DevLab RWA Platform | ERC-7943, OpenZeppelin |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Transfer between two admitted addresses | - | done | done | done | done | done |
| 2 | Transfer to an address that is not admitted | RESTRICT | refused \* | refused \* | refused | refused | refused |
| 3 | Transfer after the sender's admission is revoked | RESTRICT | refused \* | refused \* | done | refused | refused |
| 4 | Part of the balance is frozen, the rest is transferred | FREEZE | not supported | done \* | done | done | done |
| 5 | Transfer above the unfrozen amount | FREEZE | not supported | refused \* | refused | refused | refused |
| 6 | Forced transfer from a fully frozen address | SEIZE | not supported | done \* | done | done | done |
| 7 | Separate step that moves an owner to a new wallet | - | not supported | not supported | done | not supported | not supported |
| 8a | Transfer while paused | - | not supported | refused \* | refused | refused \* | not supported |
| 8b | Mint while paused | - | not supported | refused \* | done | refused \* | not supported |
| 8c | Burn while paused | - | not supported | refused \* | done | refused \* | not supported |
| 9 | Transfer to an address whose admission has expired | RESTRICT | not supported | not supported | not supported | refused \* | not supported |
| 10 | Mint to an address that is not admitted | RESTRICT | refused \* | refused \* | refused | done \* | refused \* |

\* the function or the rule behind this result belongs to the sample; the text of the standard does not define it.

## Why a step was refused

| # | Token | Revert reason |
| --- | --- | --- |
| 2 | ERC-20 with an allowlist | `NotAllowed(address)` |
| 2 | ERC-1400, UniversalToken | `"54"` |
| 2 | ERC-3643, T-REX | `"Transfer not possible"` |
| 2 | ERC-7943, DevLab RWA Platform | `RecipientNotAllowed(address)` |
| 2 | ERC-7943, OpenZeppelin | `ERC20UserRestricted(address)` |
| 3 | ERC-20 with an allowlist | `NotAllowed(address)` |
| 3 | ERC-1400, UniversalToken | `"54"` |
| 3 | ERC-7943, DevLab RWA Platform | `SenderNotAllowed(address)` |
| 3 | ERC-7943, OpenZeppelin | `ERC20UserRestricted(address)` |
| 5 | ERC-1400, UniversalToken | `"55"` |
| 5 | ERC-3643, T-REX | `"Insufficient Balance"` |
| 5 | ERC-7943, DevLab RWA Platform | `ERC7943InsufficientUnfrozenBalance(address,uint256,uint256)` |
| 5 | ERC-7943, OpenZeppelin | `ERC20InsufficientUnfrozenBalance(address,uint256,uint256)` |
| 8a | ERC-1400, UniversalToken | `"54"` |
| 8a | ERC-3643, T-REX | `"Pausable: paused"` |
| 8a | ERC-7943, DevLab RWA Platform | `EnforcedPause()` |
| 8b | ERC-1400, UniversalToken | `"54"` |
| 8b | ERC-7943, DevLab RWA Platform | `EnforcedPause()` |
| 8c | ERC-1400, UniversalToken | `"54"` |
| 8c | ERC-7943, DevLab RWA Platform | `EnforcedPause()` |
| 9 | ERC-7943, DevLab RWA Platform | `RecipientNotAllowed(address)` |
| 10 | ERC-20 with an allowlist | `NotAllowed(address)` |
| 10 | ERC-1400, UniversalToken | `"54"` |
| 10 | ERC-3643, T-REX | `"Identity is not verified."` |
| 10 | ERC-7943, OpenZeppelin | `ERC20UserRestricted(address)` |
