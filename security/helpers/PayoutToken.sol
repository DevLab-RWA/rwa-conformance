// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

/// @notice Payout currency for the templates: can block accounts and call back on receipt
contract PayoutToken {
    mapping(address account => uint256) public balanceOf;
    mapping(address holder => mapping(address spender => uint256)) public allowance;
    mapping(address account => bool) public blocked;

    address private target;
    bytes private data;
    bool public calledBack;

    error Blocked(address account);

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function setBlocked(address account, bool value) external {
        blocked[account] = value;
    }

    /// @notice Make the next transfer call `target_` before it returns
    function arm(address target_, bytes calldata data_) external {
        target = target_;
        data = data_;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _move(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        _move(from, to, amount);
        return true;
    }

    function _move(address from, address to, uint256 amount) private {
        if (blocked[to]) revert Blocked(to);
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        if (target != address(0)) {
            address callee = target;
            target = address(0);
            calledBack = true;
            (bool ignored,) = callee.call(data);
            ignored;
        }
    }
}
