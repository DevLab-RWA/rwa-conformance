// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {GasCosts} from "../src/scenarios/GasCosts.sol";
import {AllowlistERC20Adapter} from "../src/adapters/AllowlistERC20Adapter.sol";
import {ERC1400Adapter} from "../src/adapters/ERC1400Adapter.sol";
import {ERC3643Adapter} from "../src/adapters/ERC3643Adapter.sol";
import {ERC7943DevLabAdapter} from "../src/adapters/ERC7943DevLabAdapter.sol";
import {ERC7943OpenZeppelinAdapter} from "../src/adapters/ERC7943OpenZeppelinAdapter.sol";

contract AllowlistERC20Test is GasCosts, AllowlistERC20Adapter {}

contract ERC1400Test is GasCosts, ERC1400Adapter {}

contract ERC3643Test is GasCosts, ERC3643Adapter {}

contract ERC7943DevLabTest is GasCosts, ERC7943DevLabAdapter {}

contract ERC7943OpenZeppelinTest is GasCosts, ERC7943OpenZeppelinAdapter {}
