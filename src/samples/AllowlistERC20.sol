// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

/// @title AllowlistERC20
/// @notice The smallest ERC-20 with an allowlist, used as a baseline. Not for production.
contract AllowlistERC20 {
    string public constant name = "Allowlist sample";
    string public constant symbol = "ALLOW";
    uint8 public constant decimals = 18;

    address public immutable owner;
    uint256 public totalSupply;
    mapping(address account => uint256) public balanceOf;
    mapping(address holder => mapping(address spender => uint256)) public allowance;
    mapping(address account => bool) public allowed;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed holder, address indexed spender, uint256 value);
    event AllowedChanged(address indexed account, bool allowed);

    error NotOwner(address caller);
    error NotAllowed(address account);
    error InsufficientBalance(address account, uint256 balance, uint256 needed);
    error InsufficientAllowance(address spender, uint256 allowance, uint256 needed);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    constructor(address owner_) {
        owner = owner_;
    }

    function setAllowed(address account, bool value) external onlyOwner {
        allowed[account] = value;
        emit AllowedChanged(account, value);
    }

    function mint(address to, uint256 amount) external virtual onlyOwner {
        if (!allowed[to]) revert NotAllowed(to);
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function burn(uint256 amount) external {
        _debit(msg.sender, amount);
        totalSupply -= amount;
        emit Transfer(msg.sender, address(0), amount);
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external virtual returns (bool) {
        uint256 current = allowance[from][msg.sender];
        if (current < amount) revert InsufficientAllowance(msg.sender, current, amount);
        if (current != type(uint256).max) allowance[from][msg.sender] = current - amount;
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        _check(from, to);
        _debit(from, amount);
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _check(address from, address to) internal view virtual {
        if (!allowed[from]) revert NotAllowed(from);
        if (!allowed[to]) revert NotAllowed(to);
    }

    function _debit(address from, uint256 amount) internal {
        uint256 balance = balanceOf[from];
        if (balance < amount) revert InsufficientBalance(from, balance, amount);
        balanceOf[from] = balance - amount;
    }
}
