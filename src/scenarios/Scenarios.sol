// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {TokenAdapter, Outcome, Origin, Step} from "../adapters/TokenAdapter.sol";
import {Refusals} from "./Refusals.sol";

/// @title Scenarios
/// @notice Ten scenarios for any token behind a TokenAdapter
/// @dev A scenario records what the token does. It fails only when the token contradicts itself: a step
///      reported as done did not move the tokens, a refused one did, or a set-up step did not work.
abstract contract Scenarios is Test, TokenAdapter {
    uint256 internal constant SUPPLY = 100 ether;
    uint256 internal constant FROZEN = 40 ether;

    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    address internal stranger = makeAddr("stranger");

    function setUp() public virtual {
        vm.warp(1_800_000_000);
        deployShared();
        deploy();
        _done(admit(alice));
        _done(admit(bob));
        _done(admit(authority));
        _done(mint(alice, SUPPLY));
        assertEq(balanceOf(alice), SUPPLY, "mint did not credit the holder");
    }

    function test_scenario01_transferBetweenAdmitted() public {
        Outcome outcome = _transfer(alice, bob, 10 ether);
        _record("01", "Transfer between two admitted addresses", "-", outcome, Step.Transfer, Step.Transfer);
    }

    function test_scenario02_transferToNonAdmitted() public {
        assertFalse(isAdmitted(stranger), "the stranger is admitted");
        Outcome outcome = _transfer(alice, stranger, 10 ether);
        _record("02", "Transfer to an address that is not admitted", "RESTRICT", outcome, Step.Transfer, Step.Restrict);
    }

    function test_scenario03_transferAfterRevocation() public {
        _done(revoke(alice));
        assertFalse(isAdmitted(alice), "admission is still there");
        Outcome outcome = _transfer(alice, bob, 10 ether);
        _record(
            "03", "Transfer after the sender's admission is revoked", "RESTRICT", outcome, Step.Transfer, Step.Restrict
        );
    }

    function test_scenario04_transferUnfrozenRest() public {
        Outcome outcome = _freezeSome(alice, FROZEN);
        if (outcome != Outcome.NotSupported) outcome = _transfer(alice, bob, SUPPLY - FROZEN);
        _record(
            "04",
            "Part of the balance is frozen, the rest is transferred",
            "FREEZE",
            outcome,
            Step.Transfer,
            Step.Freeze
        );
    }

    function test_scenario05_transferAboveUnfrozen() public {
        Outcome outcome = _freezeSome(alice, FROZEN);
        if (outcome != Outcome.NotSupported) outcome = _transfer(alice, bob, SUPPLY - FROZEN + 1);
        _record("05", "Transfer above the unfrozen amount", "FREEZE", outcome, Step.Transfer, Step.Freeze);
    }

    function test_scenario06_seizeFromFrozen() public {
        Outcome outcome = _freezeSome(alice, SUPPLY);
        if (outcome != Outcome.NotSupported) {
            uint256[3] memory before = _state(alice, authority);
            outcome = seize(alice, authority, SUPPLY);
            _checkMove(alice, authority, SUPPLY, outcome, before);
        }
        _record("06", "Forced transfer from a fully frozen address", "SEIZE", outcome, Step.Freeze, Step.Seize);
    }

    function test_scenario07_replaceLostWallet() public {
        address fresh = makeAddr("alice, new wallet");
        uint256[3] memory before = _state(alice, fresh);
        Outcome outcome = replaceWallet(alice, fresh);
        _checkMove(alice, fresh, SUPPLY, outcome, before);
        _record(
            "07", "Separate step that moves an owner to a new wallet", "-", outcome, Step.Transfer, Step.ReplaceWallet
        );
    }

    function test_scenario08a_transferWhilePaused() public {
        Outcome outcome = _pauseAll();
        if (outcome != Outcome.NotSupported) outcome = _transfer(alice, bob, 10 ether);
        _record("08a", "Transfer while paused", "-", outcome, Step.Transfer, Step.Pause);
    }

    function test_scenario08b_mintWhilePaused() public {
        Outcome outcome = _pauseAll();
        if (outcome != Outcome.NotSupported) outcome = _mint(bob, 10 ether);
        _record("08b", "Mint while paused", "-", outcome, Step.Mint, Step.Pause);
    }

    function test_scenario08c_burnWhilePaused() public {
        Outcome outcome = _pauseAll();
        if (outcome != Outcome.NotSupported) {
            uint256 supply = totalSupply();
            outcome = burn(alice, 10 ether);
            uint256 burned = outcome == Outcome.Done ? 10 ether : 0;
            assertEq(balanceOf(alice), SUPPLY - burned, "burn result does not match the balance");
            assertEq(totalSupply(), supply - burned, "burn result does not match the supply");
        }
        _record("08c", "Burn while paused", "-", outcome, Step.Burn, Step.Pause);
    }

    function test_scenario09_transferAfterExpiry() public {
        address carol = makeAddr("carol");
        Outcome outcome = admitUntil(carol, uint64(block.timestamp + 1 days));
        if (outcome != Outcome.NotSupported) {
            _done(outcome);
            assertTrue(isAdmitted(carol), "admission does not work before its end");
            vm.warp(block.timestamp + 1 days + 1);
            outcome = _transfer(alice, carol, 10 ether);
        }
        _record(
            "09",
            "Transfer to an address whose admission has expired",
            "RESTRICT",
            outcome,
            Step.Transfer,
            Step.AdmitUntil
        );
    }

    function test_scenario10_mintToNonAdmitted() public {
        assertFalse(isAdmitted(stranger), "the stranger is admitted");
        Outcome outcome = _mint(stranger, 10 ether);
        _record("10", "Mint to an address that is not admitted", "RESTRICT", outcome, Step.Mint, Step.Restrict);
    }

    function _transfer(address from, address to, uint256 amount) private returns (Outcome outcome) {
        uint256[3] memory before = _state(from, to);
        outcome = transfer(from, to, amount);
        _checkMove(from, to, amount, outcome, before);
    }

    function _mint(address to, uint256 amount) private returns (Outcome outcome) {
        uint256 balance = balanceOf(to);
        uint256 supply = totalSupply();
        outcome = mint(to, amount);
        uint256 minted = outcome == Outcome.Done ? amount : 0;
        assertEq(balanceOf(to), balance + minted, "mint result does not match the balance");
        assertEq(totalSupply(), supply + minted, "mint result does not match the supply");
    }

    function _freezeSome(address account, uint256 amount) private returns (Outcome outcome) {
        outcome = freeze(account, amount);
        if (outcome == Outcome.NotSupported) return outcome;
        _done(outcome);
        assertEq(frozenOf(account), amount, "freeze did not change the frozen amount");
    }

    function _pauseAll() private returns (Outcome outcome) {
        outcome = pause();
        if (outcome != Outcome.NotSupported) _done(outcome);
    }

    function _state(address from, address to) private view returns (uint256[3] memory) {
        return [balanceOf(from), balanceOf(to), totalSupply()];
    }

    function _checkMove(address from, address to, uint256 amount, Outcome outcome, uint256[3] memory before)
        private
        view
    {
        uint256 moved = outcome == Outcome.Done ? amount : 0;
        assertEq(balanceOf(from), before[0] - moved, "result does not match the sender's balance");
        assertEq(balanceOf(to), before[1] + moved, "result does not match the recipient's balance");
        assertEq(totalSupply(), before[2], "a transfer changed the supply");
    }

    function _done(Outcome outcome) internal pure {
        require(outcome == Outcome.Done, "a set-up step did not work");
    }

    /// @dev One line for tools/report. The origin is the weaker one of the two steps behind the result.
    function _record(string memory id, string memory name, string memory action, Outcome outcome, Step a, Step b)
        private
        view
    {
        Origin from = origin(a) > origin(b) ? origin(a) : origin(b);
        assertEq(outcome == Outcome.NotSupported, from == Origin.Absent, "outcome contradicts the declared origin");
        string memory reason = outcome == Outcome.Refused ? Refusals.text(refusal) : "";
        string[3] memory outcomes = ["done", "refused", "not supported"];
        console.log(
            string.concat(
                "SCENARIO|",
                title(),
                "|",
                id,
                "|",
                name,
                "|",
                action,
                "|",
                string.concat(
                    outcomes[uint256(outcome)], "|", from == Origin.Sample ? "sample" : "standard", "|", reason
                )
            )
        );
    }
}
