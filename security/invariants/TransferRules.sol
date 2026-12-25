// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {TokenAdapter, Outcome} from "../../src/adapters/TokenAdapter.sol";

/// @title TransferRules
/// @notice Random steps against a permissioned token; checks supply, admission, freezes and pause
/// @dev Inherit it together with your TokenAdapter
abstract contract TransferRules is Test, TokenAdapter {
    address[4] internal actors;
    uint256 internal minted;
    uint256 internal burned;
    bool internal isPaused;

    uint256 internal receivedWithoutAdmission;
    uint256 internal frozenTokensSpent;
    uint256 internal movedWhilePaused;
    uint256 internal transfersDone;

    function setUp() public virtual {
        deployShared();
        deploy();
        actors = [makeAddr("actor 1"), makeAddr("actor 2"), makeAddr("actor 3"), authority];
        for (uint256 i; i < actors.length; ++i) {
            require(admit(actors[i]) == Outcome.Done, "an actor was not admitted");
        }
        act_mint(0, 1000 ether);
        act_mint(1, 1000 ether);
        require(minted == 2000 ether, "the first mint did not work");

        bytes4[] memory actions = new bytes4[](8);
        actions[0] = this.act_transfer.selector;
        actions[1] = this.act_admit.selector;
        actions[2] = this.act_revoke.selector;
        actions[3] = this.act_mint.selector;
        actions[4] = this.act_burn.selector;
        actions[5] = this.act_freeze.selector;
        actions[6] = this.act_seize.selector;
        actions[7] = this.act_togglePause.selector;
        targetSelector(FuzzSelector({addr: address(this), selectors: actions}));
        targetContract(address(this));
    }

    /// @dev Half of the transfers go through an allowance
    function act_transfer(uint256 fromSeed, uint256 toSeed, uint256 amount, bool viaSpender) public {
        address from = actors[fromSeed % 4];
        address to = actors[toSeed % 4];
        uint256 balance = balanceOf(from);
        if (from == to || balance == 0) return;
        amount = bound(amount, 1, balance);
        uint256 frozen = frozenOf(from);
        uint256 free = balance > frozen ? balance - frozen : 0;
        bool admitted = isAdmitted(to);
        Outcome outcome;
        if (viaSpender) {
            address spender = makeAddr("spender");
            if (approve(from, spender, amount) != Outcome.Done) return;
            outcome = transferFrom(spender, from, to, amount);
        } else {
            outcome = transfer(from, to, amount);
        }
        if (outcome != Outcome.Done) return;
        transfersDone++;
        if (!admitted) receivedWithoutAdmission++;
        if (amount > free) frozenTokensSpent++;
        if (isPaused) movedWhilePaused++;
    }

    function act_admit(uint256 seed) public {
        admit(actors[seed % 4]);
    }

    function act_revoke(uint256 seed) public {
        revoke(actors[seed % 4]);
    }

    function act_mint(uint256 seed, uint256 amount) public {
        amount = bound(amount, 1, 1000 ether);
        if (mint(actors[seed % 4], amount) == Outcome.Done) minted += amount;
    }

    function act_burn(uint256 seed, uint256 amount) public {
        address from = actors[seed % 4];
        uint256 balance = balanceOf(from);
        if (balance == 0) return;
        amount = bound(amount, 1, balance);
        if (burn(from, amount) == Outcome.Done) burned += amount;
    }

    function act_freeze(uint256 seed, uint256 amount) public {
        address account = actors[seed % 4];
        uint256 balance = balanceOf(account);
        uint256 frozen = frozenOf(account);
        if (balance <= frozen) return;
        freeze(account, bound(amount, 1, balance - frozen));
    }

    function act_seize(uint256 seed, uint256 amount) public {
        address from = actors[seed % 3];
        uint256 balance = balanceOf(from);
        if (balance != 0) seize(from, authority, bound(amount, 1, balance));
    }

    function act_togglePause() public {
        if ((isPaused ? unpause() : pause()) == Outcome.Done) isPaused = !isPaused;
    }

    /// @dev Proves that the actions reach the token
    function test_actionsReachTheToken() public {
        act_transfer(0, 1, 1 ether, false);
        assertEq(transfersDone, 1, "a plain transfer did not work");
        act_transfer(0, 1, 1 ether, true);
        assertEq(transfersDone, 2, "a transfer through an allowance did not work");
        act_burn(0, 1 ether);
        assertEq(burned, 1 ether, "a plain burn did not work");
    }

    function invariant_supplyIsMintedMinusBurned() public view {
        assertEq(totalSupply(), minted - burned, "supply changed without a mint or burn");
    }

    function invariant_balancesAddUpToSupply() public view {
        uint256 sum;
        for (uint256 i; i < actors.length; ++i) {
            sum += balanceOf(actors[i]);
        }
        assertEq(sum, totalSupply(), "balances do not add up to the supply");
    }

    function invariant_onlyAdmittedReceive() public view {
        assertEq(receivedWithoutAdmission, 0, "tokens reached an address without admission");
    }

    function invariant_frozenTokensStay() public view {
        assertEq(frozenTokensSpent, 0, "frozen tokens were spent");
    }

    function invariant_noTransferWhilePaused() public view {
        assertEq(movedWhilePaused, 0, "tokens moved during a pause");
    }
}
