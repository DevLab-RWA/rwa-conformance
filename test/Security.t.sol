// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {AccessAttacks} from "../security/adversarial/AccessAttacks.sol";
import {MintAttacks} from "../security/adversarial/MintAttacks.sol";
import {PayoutAttacks} from "../security/adversarial/PayoutAttacks.sol";
import {IncomeRules} from "../security/invariants/IncomeRules.sol";
import {RedemptionRules} from "../security/invariants/RedemptionRules.sol";
import {SupplyRules} from "../security/invariants/SupplyRules.sol";
import {TransferRules} from "../security/invariants/TransferRules.sol";
import {AllowlistERC20Adapter} from "../src/adapters/AllowlistERC20Adapter.sol";
import {ERC1400Adapter} from "../src/adapters/ERC1400Adapter.sol";
import {ERC3643Adapter} from "../src/adapters/ERC3643Adapter.sol";
import {ERC7943DevLabAdapter} from "../src/adapters/ERC7943DevLabAdapter.sol";
import {ERC7943OpenZeppelinAdapter} from "../src/adapters/ERC7943OpenZeppelinAdapter.sol";
import {
    AttestedMinterAdapter,
    DeskPayoutAdapter,
    IncomePoolAdapter,
    PoolPayoutAdapter,
    RedemptionDeskAdapter
} from "./adapters/SampleAdapters.sol";

contract AllowlistERC20TransferRules is TransferRules, AllowlistERC20Adapter {}

contract AllowlistERC20AccessAttacks is AccessAttacks, AllowlistERC20Adapter {}

contract ERC1400TransferRules is TransferRules, ERC1400Adapter {}

contract ERC1400AccessAttacks is AccessAttacks, ERC1400Adapter {}

contract ERC3643TransferRules is TransferRules, ERC3643Adapter {}

contract ERC3643AccessAttacks is AccessAttacks, ERC3643Adapter {}

contract ERC7943DevLabTransferRules is TransferRules, ERC7943DevLabAdapter {}

contract ERC7943DevLabAccessAttacks is AccessAttacks, ERC7943DevLabAdapter {}

contract ERC7943OpenZeppelinTransferRules is TransferRules, ERC7943OpenZeppelinAdapter {}

contract ERC7943OpenZeppelinAccessAttacks is AccessAttacks, ERC7943OpenZeppelinAdapter {}

contract MinterSupplyRules is SupplyRules, AttestedMinterAdapter {}

contract MinterAttacks is MintAttacks, AttestedMinterAdapter {}

contract DeskRedemptionRules is RedemptionRules, RedemptionDeskAdapter {}

contract DeskPayoutAttacks is PayoutAttacks, DeskPayoutAdapter {}

contract PoolIncomeRules is IncomeRules, IncomePoolAdapter {}

contract PoolPayoutAttacks is PayoutAttacks, PoolPayoutAdapter {}
