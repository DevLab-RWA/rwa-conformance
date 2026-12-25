// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {PayoutAdapter} from "../adapters/PayoutAdapter.sol";
import {GreedyHolder} from "../helpers/GreedyHolder.sol";
import {PayoutToken} from "../helpers/PayoutToken.sol";

/// @title PayoutAttacks
/// @notice Double claims, re-entry through the payout currency and a blocked recipient
abstract contract PayoutAttacks is PayoutAdapter {
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    function setUp() public virtual {
        vm.warp(1_800_000_000);
        payout = new PayoutToken();
        deployPayout();
    }

    function test_claimPaysOnce() public {
        uint256 id = openClaim(alice, 100);
        openClaim(bob, 100);
        assertTrue(_claim(alice, id), "a valid claim was refused");
        assertEq(payout.balanceOf(alice), 100);
        _claim(alice, id);
        assertEq(payout.balanceOf(alice), 100, "one claim was paid twice");
    }

    /// @dev The holder is a contract that claims again while it is being paid
    function test_reentryPaysOnce() public {
        GreedyHolder greedy = new GreedyHolder();
        uint256 id = openClaim(address(greedy), 100);
        openClaim(bob, 100);
        (address target, bytes memory data) = claimCall(id);
        greedy.prepare(target, data);
        payout.arm(address(greedy), abi.encodeCall(GreedyHolder.again, ()));
        _claim(address(greedy), id);
        assertTrue(payout.calledBack(), "the currency never called back");
        assertLe(payout.balanceOf(address(greedy)), 100, "re-entry was paid twice");
    }

    /// @dev One recipient blocked by the currency neither loses the claim nor stops the others
    function test_blockedRecipientKeepsClaim() public {
        uint256 first = openClaim(alice, 100);
        uint256 second = openClaim(bob, 50);
        payout.setBlocked(alice, true);
        assertFalse(_claim(alice, first), "a failed payment was reported as paid");
        assertTrue(_claim(bob, second), "one blocked holder stopped another");
        assertEq(payout.balanceOf(bob), 50);
        payout.setBlocked(alice, false);
        assertTrue(_claim(alice, first), "the claim was lost");
        assertEq(payout.balanceOf(alice), 100);
    }

    function _claim(address holder, uint256 id) internal returns (bool ok) {
        (address target, bytes memory data) = claimCall(id);
        vm.prank(holder);
        (ok,) = target.call(data);
    }
}
