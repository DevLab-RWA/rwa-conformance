// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {PayoutToken} from "../helpers/PayoutToken.sol";

/// @notice Connects any contract that owes money to holders: redemption, income or a refund
abstract contract PayoutAdapter is Test {
    PayoutToken internal payout;

    /// @dev Deploy the contract with `payout` as its currency
    function deployPayout() public virtual;

    /// @notice Create a claim that is already funded with exactly `amount`
    function openClaim(address holder, uint256 amount) public virtual returns (uint256 id);

    /// @notice Contract and call data that pay a claim, sent by the holder
    function claimCall(uint256 id) public view virtual returns (address target, bytes memory data);
}
