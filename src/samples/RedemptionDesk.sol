// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {IERC20} from "./IERC20.sol";

/// @title RedemptionDesk
/// @notice Smallest redemption at the first price published after the request. Not for production.
/// @dev Both tokens have to revert or return true. Settled tokens go to the owner.
contract RedemptionDesk {
    enum Status {
        None,
        Open,
        Settled,
        Closed
    }

    struct Request {
        address holder;
        uint256 amount;
        uint256 round;
        uint256 owed;
        Status status;
    }

    address public immutable owner;
    IERC20 public immutable token;
    IERC20 public immutable currency;
    uint256[] public prices;
    Request[] public requests;

    event Requested(uint256 indexed id, address indexed holder, uint256 amount);
    event PricePublished(uint256 indexed round, uint256 price);
    event Settled(uint256 indexed id, uint256 owed);
    event Claimed(uint256 indexed id, uint256 paid);
    event Cancelled(uint256 indexed id);

    error NotOwner(address caller);
    error NotHolder(address caller);
    error WrongStatus(uint256 id);
    error NoLaterPrice(uint256 id);
    error ZeroValue();
    error TransferFailed();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor(address owner_, IERC20 token_, IERC20 currency_) {
        owner = owner_;
        token = token_;
        currency = currency_;
    }

    function publishPrice(uint256 price) external onlyOwner {
        if (price == 0) revert ZeroValue();
        emit PricePublished(prices.length, price);
        prices.push(price);
    }

    function request(uint256 amount) external returns (uint256 id) {
        if (amount == 0) revert ZeroValue();
        id = requests.length;
        requests.push(Request(msg.sender, amount, _roundFor(), 0, Status.Open));
        emit Requested(id, msg.sender, amount);
        if (!token.transferFrom(msg.sender, address(this), amount)) revert TransferFailed();
    }

    function settle(uint256 id) external onlyOwner {
        Request storage r = _inStatus(id, Status.Open);
        if (r.round >= prices.length) revert NoLaterPrice(id);
        uint256 owed = quote(r.amount, prices[r.round]);
        r.owed = owed;
        r.status = Status.Settled;
        emit Settled(id, owed);
        if (!currency.transferFrom(owner, address(this), owed)) revert TransferFailed();
        if (!token.transfer(owner, r.amount)) revert TransferFailed();
    }

    function claim(uint256 id) external {
        Request storage r = _inStatus(id, Status.Settled);
        r.status = Status.Closed;
        emit Claimed(id, r.owed);
        if (!currency.transfer(r.holder, r.owed)) revert TransferFailed();
    }

    function cancel(uint256 id) external {
        Request storage r = _inStatus(id, Status.Open);
        if (msg.sender != r.holder) revert NotHolder(msg.sender);
        r.status = Status.Closed;
        emit Cancelled(id);
        if (!token.transfer(r.holder, r.amount)) revert TransferFailed();
    }

    /// @notice Payout for an amount, rounded down in favour of the fund
    function quote(uint256 amount, uint256 price) public pure returns (uint256) {
        return amount * price / 1e18;
    }

    /// @dev Index of the first price that does not exist yet
    function _roundFor() internal view virtual returns (uint256) {
        return prices.length;
    }

    function _inStatus(uint256 id, Status status) private view returns (Request storage r) {
        if (id >= requests.length || requests[id].status != status) revert WrongStatus(id);
        return requests[id];
    }
}
