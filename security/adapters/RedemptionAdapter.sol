// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {PayoutToken} from "../helpers/PayoutToken.sol";

/// @notice Connects a redemption contract that pays at the first price published after the request
abstract contract RedemptionAdapter is Test {
    PayoutToken internal payout;

    /// @dev Deploy the contract with `payout` as its currency and give both holders tokens to redeem
    function deployRedemption(address[2] memory holders) public virtual;
    function request(address holder, uint256 amount) public virtual returns (bool ok, uint256 id);
    function cancel(address caller, uint256 id) public virtual returns (bool ok);
    /// @notice Account that may publish a price
    function pricer() public view virtual returns (address);
    function publishPrice(address caller, uint256 price) public virtual returns (bool ok);
    function settle(uint256 id) public virtual returns (bool ok);
    function claim(uint256 id) public virtual returns (bool ok);
    /// @notice Price that pays one smallest unit of money for one smallest unit of the token
    function priceScale() public view virtual returns (uint256);
    function redeemableBalance(address account) public view virtual returns (uint256);
    /// @notice Address that holds the requested tokens and the money for settled requests
    function custody() public view virtual returns (address);
}
