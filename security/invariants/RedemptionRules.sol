// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {RedemptionAdapter} from "../adapters/RedemptionAdapter.sol";
import {PayoutToken} from "../helpers/PayoutToken.sol";

/// @title RedemptionRules
/// @notice Requested tokens and settled money stay in custody; the price is one nobody knew at the request
abstract contract RedemptionRules is RedemptionAdapter {
    enum State {
        Open,
        Settled,
        Closed
    }

    struct Order {
        uint256 id;
        address holder;
        uint256 amount;
        uint256 round;
        uint256 owed;
        State state;
    }

    address[2] internal holders;
    Order[] internal orders;
    uint256[] internal prices;

    uint256 internal openTokens;
    uint256 internal openMoney;
    uint256 internal settledTooEarly;
    uint256 internal wrongPrice;
    uint256 internal wrongPayment;
    uint256 internal foreignCancels;

    function setUp() public virtual {
        payout = new PayoutToken();
        holders = [makeAddr("holder 1"), makeAddr("holder 2")];
        deployRedemption(holders);
        act_publish(1e18);
        require(prices.length == 1, "the first price was refused");
        bytes4[] memory actions = new bytes4[](5);
        actions[0] = this.act_request.selector;
        actions[1] = this.act_publish.selector;
        actions[2] = this.act_settle.selector;
        actions[3] = this.act_claim.selector;
        actions[4] = this.act_cancel.selector;
        targetSelector(FuzzSelector({addr: address(this), selectors: actions}));
        targetContract(address(this));
    }

    function act_request(uint256 seed, uint256 amount) public {
        address holder = holders[seed % 2];
        uint256 balance = redeemableBalance(holder);
        if (balance == 0) return;
        amount = bound(amount, 1, balance);
        (bool ok, uint256 id) = request(holder, amount);
        require(ok, "a plain request was refused");
        orders.push(Order(id, holder, amount, prices.length, 0, State.Open));
        openTokens += amount;
    }

    function act_publish(uint256 price) public {
        price = bound(price, 1e15, 1e21);
        if (publishPrice(pricer(), price)) prices.push(price);
    }

    function act_settle(uint256 seed) public {
        if (orders.length == 0) return;
        Order storage order = orders[seed % orders.length];
        uint256 before = payout.balanceOf(custody());
        if (!settle(order.id)) return;
        if (order.state != State.Open || prices.length <= order.round) {
            settledTooEarly++;
            return;
        }
        uint256 owed = payout.balanceOf(custody()) - before;
        // Rounded down, in favour of the fund
        if (owed != order.amount * prices[order.round] / priceScale()) wrongPrice++;
        order.state = State.Settled;
        order.owed = owed;
        openTokens -= order.amount;
        openMoney += owed;
    }

    function act_claim(uint256 seed) public {
        if (orders.length == 0) return;
        Order storage order = orders[seed % orders.length];
        uint256 before = payout.balanceOf(order.holder);
        bool ok = claim(order.id);
        uint256 paid = payout.balanceOf(order.holder) - before;
        uint256 due = order.state == State.Settled ? order.owed : 0;
        if (paid != (ok ? due : 0) || (ok && order.state != State.Settled)) wrongPayment++;
        if (!ok || order.state != State.Settled) return;
        order.state = State.Closed;
        openMoney -= order.owed;
    }

    function act_cancel(uint256 seed, bool byHolder) public {
        if (orders.length == 0) return;
        Order storage order = orders[seed % orders.length];
        address caller = byHolder ? order.holder : makeAddr("outsider");
        if (!cancel(caller, order.id)) return;
        if (!byHolder || order.state != State.Open) {
            foreignCancels++;
            return;
        }
        order.state = State.Closed;
        openTokens -= order.amount;
    }

    /// @dev Proves that the actions reach the contract
    function test_actionsReachTheContract() public {
        act_request(0, 1e18);
        act_publish(2e18);
        act_settle(0);
        assertEq(uint8(orders[0].state), uint8(State.Settled), "settlement did not work");
        act_claim(0);
        assertEq(uint8(orders[0].state), uint8(State.Closed), "claim did not work");
        act_request(0, 1e18);
        act_cancel(1, true);
        assertEq(uint8(orders[1].state), uint8(State.Closed), "cancel did not work");
    }

    function test_outsiderCannotPublishPrice() public {
        assertFalse(publishPrice(makeAddr("outsider"), 1e18), "an outsider published a price");
    }

    function invariant_requestedTokensInCustody() public view {
        assertEq(redeemableBalance(custody()), openTokens, "custody differs from the open requests");
    }

    function invariant_settledMoneyInCustody() public view {
        assertEq(payout.balanceOf(custody()), openMoney, "custody differs from the settled money");
    }

    function invariant_pricePublishedAfterRequest() public view {
        assertEq(settledTooEarly, 0, "settled without a later price");
        assertEq(wrongPrice, 0, "settled at another price or rounding");
    }

    function invariant_paidOnceAndExactly() public view {
        assertEq(wrongPayment, 0, "a claim paid a wrong amount");
    }

    function invariant_onlyHolderCancelsOpenRequest() public view {
        assertEq(foreignCancels, 0, "a request was cancelled wrongly");
    }
}
