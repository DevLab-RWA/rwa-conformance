// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {IERC20} from "./IERC20.sol";

/// @title IncomePool
/// @notice Smallest funded income payment to a list of holders. Not for production.
/// @dev The currency has to revert or return true
contract IncomePool {
    address public immutable owner;
    IERC20 public immutable currency;
    uint256 public count;
    mapping(uint256 id => uint64) public endOf;
    mapping(uint256 id => uint256) public unclaimed;
    mapping(uint256 id => mapping(address holder => uint256)) public due;

    event Opened(uint256 indexed id, uint256 total, uint64 end);
    event Claimed(uint256 indexed id, address indexed holder, uint256 amount);
    event Reclaimed(uint256 indexed id, uint256 amount);

    error NotOwner(address caller);
    error BadList();
    error NothingDue(uint256 id, address holder);
    error NotEnded(uint256 id);
    error TransferFailed();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor(address owner_, IERC20 currency_) {
        owner = owner_;
        currency = currency_;
    }

    function open(address[] calldata holders, uint256[] calldata amounts, uint64 end)
        external
        onlyOwner
        returns (uint256 id)
    {
        if (holders.length != amounts.length || end <= block.timestamp) revert BadList();
        id = count++;
        uint256 total;
        for (uint256 i; i < holders.length; ++i) {
            due[id][holders[i]] += amounts[i];
            total += amounts[i];
        }
        endOf[id] = end;
        unclaimed[id] = total;
        emit Opened(id, total, end);
        if (!currency.transferFrom(owner, address(this), total)) revert TransferFailed();
    }

    function claim(uint256 id, address holder) external virtual {
        uint256 amount = due[id][holder];
        if (amount == 0 || unclaimed[id] == 0) revert NothingDue(id, holder);
        due[id][holder] = 0;
        unclaimed[id] -= amount;
        emit Claimed(id, holder, amount);
        if (!currency.transfer(holder, amount)) revert TransferFailed();
    }

    function reclaim(uint256 id) external onlyOwner {
        uint256 amount = unclaimed[id];
        if (id >= count || block.timestamp <= endOf[id]) revert NotEnded(id);
        if (amount == 0) revert NothingDue(id, owner);
        unclaimed[id] = 0;
        emit Reclaimed(id, amount);
        if (!currency.transfer(owner, amount)) revert TransferFailed();
    }
}
