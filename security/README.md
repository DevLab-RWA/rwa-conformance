# Security templates

Tests that you can run on your own contract. Each one is an abstract contract: you connect your contract through an
adapter, and the tests come with it.

| Template | Checks | Adapter |
| --- | --- | --- |
| [TransferRules](invariants/TransferRules.sol) | supply, admission of the recipient, freezes and pause under random transfers, also through an allowance | [TokenAdapter](../src/adapters/TokenAdapter.sol) |
| [AccessAttacks](adversarial/AccessAttacks.sol) | an outsider tries every privileged step and spends without an allowance | [TokenAdapter](../src/adapters/TokenAdapter.sol) |
| [SupplyRules](invariants/SupplyRules.sol) | supply equals the amounts signed by the auditor | [MintAdapter](adapters/MintAdapter.sol) |
| [MintAttacks](adversarial/MintAttacks.sol) | forged, changed, expired and repeated signatures | [MintAdapter](adapters/MintAdapter.sol) |
| [RedemptionRules](invariants/RedemptionRules.sol) | custody of tokens and money, price published after the request, rounding down | [RedemptionAdapter](adapters/RedemptionAdapter.sol) |
| [IncomeRules](invariants/IncomeRules.sol) | funded payments, each holder paid once, nothing returned before the end | [IncomeAdapter](adapters/IncomeAdapter.sol) |
| [PayoutAttacks](adversarial/PayoutAttacks.sol) | double claims, re-entry, a blocked recipient | [PayoutAdapter](adapters/PayoutAdapter.sol) |

They generalize the tests of [rwa-platform-evm](https://github.com/DevLab-RWA/rwa-platform-evm/tree/v4.0.0/contracts/test).

## Your own token

1. Copy the adapter from [src/adapters](../src/adapters) that is closest to your token and change the calls. A step that
   your token does not have returns `Outcome.NotSupported`. Update `origin()` too: `Absent` for a step that returns
   `NotSupported`, `Standard` or `Sample` for the others.
2. Add a test file:

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {TransferRules} from "../security/invariants/TransferRules.sol";
import {AccessAttacks} from "../security/adversarial/AccessAttacks.sol";
import {Scenarios} from "../src/scenarios/Scenarios.sol";
import {MyTokenAdapter} from "../src/adapters/MyTokenAdapter.sol";

contract MyTokenTransferRules is TransferRules, MyTokenAdapter {}

contract MyTokenAccessAttacks is AccessAttacks, MyTokenAdapter {}

contract MyTokenScenarios is Scenarios, MyTokenAdapter {}
```

3. Run `forge test`. If a scenario stops with `UnknownRefusal`, add the error of your token to the list in
   [Refusals.sol](../src/scenarios/Refusals.sol).

[test/adapters/SampleAdapters.sol](../test/adapters/SampleAdapters.sol) shows the other adapters on small contracts.
`make broken` runs the templates on contracts with a deliberate flaw and checks that each flaw is found.

A passed template shows that these particular attacks did not work. It does not replace a review of your contract. Not
covered: signatures of contracts (ERC-1271), a recipient inside the signed data, upgrades and price feeds. A mint to an
address without admission and a sender without admission are recorded by the scenarios, because standards treat them
differently.

## Checklist and incidents

[checklist.md](checklist.md) lists what to check in the contracts and in operation. [incidents](incidents/README.md)
describes six real cases, with the checklist items and the rwa-watch rules that apply to them.
