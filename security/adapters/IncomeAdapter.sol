// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {PayoutToken} from "../helpers/PayoutToken.sol";

/// @notice Connects a contract that pays income to a list of holders
abstract contract IncomeAdapter is Test {
    PayoutToken internal payout;

    /// @dev Deploy the contract with `payout` as its currency
    function deployIncome() public virtual;
    /// @notice Account that may open a payment
    function payer() public view virtual returns (address);
    function open(address caller, address[2] memory holders, uint256[2] memory amounts, uint64 end)
        public
        virtual
        returns (bool ok, uint256 id);
    function claim(uint256 id, address holder) public virtual returns (bool ok);
    /// @notice Return what nobody claimed after the end
    function reclaim(uint256 id) public virtual returns (bool ok);
    function custody() public view virtual returns (address);
    function treasury() public view virtual returns (address);
}
