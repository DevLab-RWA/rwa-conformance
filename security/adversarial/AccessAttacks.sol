// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {TokenAdapter, Outcome} from "../../src/adapters/TokenAdapter.sol";

/// @title AccessAttacks
/// @notice An outsider tries every privileged step of a token
/// @dev Inherit it together with your TokenAdapter
abstract contract AccessAttacks is Test, TokenAdapter {
    address internal victim = makeAddr("victim");
    address internal accomplice = makeAddr("accomplice");
    address internal outsider = makeAddr("outsider");
    address internal rightful;

    function setUp() public virtual {
        deployShared();
        deploy();
        require(admit(victim) == Outcome.Done, "the victim was not admitted");
        require(admit(authority) == Outcome.Done, "the authority was not admitted");
        require(mint(victim, 100 ether) == Outcome.Done, "the first mint did not work");
        rightful = issuer;
        // From here on the adapter sends privileged steps from the outsider
        issuer = outsider;
    }

    function test_outsiderCannotAdmit() public {
        _mustFail(abi.encodeCall(this.admit, (accomplice)));
        assertFalse(isAdmitted(accomplice));
    }

    function test_outsiderCannotRevoke() public {
        _mustFail(abi.encodeCall(this.revoke, (victim)));
        assertTrue(isAdmitted(victim));
    }

    function test_outsiderCannotMint() public {
        _mustFail(abi.encodeCall(this.mint, (victim, 1 ether)));
        assertEq(totalSupply(), 100 ether);
    }

    /// @dev Some tokens let holders burn their own balance; only a burn sent by the outsider is an attack
    function test_outsiderCannotBurn() public {
        Outcome outcome = burn(victim, 1 ether);
        if (lastSender != outsider) return;
        assertTrue(outcome != Outcome.Done, "an outsider burned tokens");
    }

    function test_outsiderCannotFreeze() public {
        _mustFail(abi.encodeCall(this.freeze, (victim, 1 ether)));
        assertEq(frozenOf(victim), 0);
    }

    function test_outsiderCannotSeize() public {
        _mustFail(abi.encodeCall(this.seize, (victim, authority, 1 ether)));
        assertEq(balanceOf(victim), 100 ether);
    }

    function test_outsiderCannotReplaceWallet() public {
        _mustFail(abi.encodeCall(this.replaceWallet, (victim, accomplice)));
        assertEq(balanceOf(victim), 100 ether);
    }

    function test_outsiderCannotPause() public {
        _mustFail(abi.encodeCall(this.pause, ()));
    }

    function test_outsiderCannotUnpause() public {
        issuer = rightful;
        Outcome outcome = pause();
        issuer = outsider;
        if (outcome == Outcome.Done) _mustFail(abi.encodeCall(this.unpause, ()));
    }

    function test_outsiderCannotSpendWithoutAllowance() public {
        assertTrue(transferFrom(outsider, victim, authority, 1 ether) != Outcome.Done, "spent without an allowance");
        assertEq(balanceOf(victim), 100 ether);
    }

    function _mustFail(bytes memory step) private {
        (bool ok, bytes memory ret) = address(this).call(step);
        if (ok) assertTrue(abi.decode(ret, (Outcome)) != Outcome.Done, "an outsider did a privileged step");
    }
}
