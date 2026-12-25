// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {IncomeAdapter} from "../adapters/IncomeAdapter.sol";
import {PayoutToken} from "../helpers/PayoutToken.sol";

/// @title IncomeRules
/// @notice Every payment is funded, each holder is paid once, the rest returns to the treasury
abstract contract IncomeRules is IncomeAdapter {
    address[2] internal holders;
    uint256[] internal ids;
    mapping(uint256 id => mapping(address holder => uint256)) internal due;
    mapping(uint256 id => uint256) internal unclaimed;
    mapping(uint256 id => uint64) internal endOf;

    uint256 internal held;
    uint256 internal claims;
    uint256 internal returned;
    uint256 internal wrongPayment;
    uint256 internal returnedTooEarly;

    function setUp() public virtual {
        vm.warp(1_800_000_000);
        payout = new PayoutToken();
        holders = [makeAddr("holder 1"), makeAddr("holder 2")];
        deployIncome();
        bytes4[] memory actions = new bytes4[](4);
        actions[0] = this.act_open.selector;
        actions[1] = this.act_claim.selector;
        actions[2] = this.act_reclaim.selector;
        actions[3] = this.act_wait.selector;
        targetSelector(FuzzSelector({addr: address(this), selectors: actions}));
        targetContract(address(this));
    }

    function act_open(uint256 a, uint256 b) public {
        uint256[2] memory amounts = [bound(a, 1, 1e24), bound(b, 1, 1e24)];
        uint64 end = uint64(block.timestamp + 30 days);
        (bool ok, uint256 id) = open(payer(), holders, amounts, end);
        if (!ok) return;
        endOf[id] = end;
        ids.push(id);
        due[id][holders[0]] = amounts[0];
        due[id][holders[1]] = amounts[1];
        unclaimed[id] = amounts[0] + amounts[1];
        held += unclaimed[id];
    }

    function act_claim(uint256 seed, uint256 who) public {
        if (ids.length == 0) return;
        uint256 id = ids[seed % ids.length];
        address holder = holders[who % 2];
        uint256 before = payout.balanceOf(holder);
        bool ok = claim(id, holder);
        uint256 paid = payout.balanceOf(holder) - before;
        if (paid != (ok ? due[id][holder] : 0) || (ok && paid == 0)) wrongPayment++;
        if (!ok) return;
        claims++;
        held -= due[id][holder];
        unclaimed[id] -= due[id][holder];
        due[id][holder] = 0;
    }

    function act_reclaim(uint256 seed) public {
        if (ids.length == 0) return;
        uint256 id = ids[seed % ids.length];
        uint256 before = payout.balanceOf(treasury());
        if (!reclaim(id)) return;
        if (block.timestamp <= endOf[id]) returnedTooEarly++;
        if (payout.balanceOf(treasury()) - before != unclaimed[id]) wrongPayment++;
        returned++;
        held -= unclaimed[id];
        unclaimed[id] = 0;
        due[id][holders[0]] = 0;
        due[id][holders[1]] = 0;
    }

    function act_wait(uint256 time) public {
        vm.warp(block.timestamp + bound(time, 1 hours, 20 days));
    }

    /// @dev Proves that the actions reach the contract
    function test_actionsReachTheContract() public {
        act_open(5, 7);
        act_claim(0, 0);
        assertEq(claims, 1, "claim did not work");
        vm.warp(block.timestamp + 31 days);
        act_reclaim(0);
        assertEq(returned, 1, "reclaim did not work");
    }

    function test_outsiderCannotOpen() public {
        (bool ok,) = open(makeAddr("outsider"), holders, [uint256(5), 7], uint64(block.timestamp + 30 days));
        assertFalse(ok, "an outsider opened a payment");
    }

    function invariant_nothingReturnsBeforeTheEnd() public view {
        assertEq(returnedTooEarly, 0, "unclaimed money was returned before the end");
    }

    function invariant_moneyCoversUnclaimed() public view {
        assertEq(payout.balanceOf(custody()), held, "custody differs from the unclaimed money");
    }

    function invariant_paidOnceAndExactly() public view {
        assertEq(wrongPayment, 0, "a claim paid a wrong amount");
    }
}
