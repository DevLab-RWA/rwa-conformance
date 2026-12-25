// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.31;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ERC20uRWA} from "@openzeppelin/community-contracts/token/ERC20/extensions/ERC20uRWA.sol";

/// @notice Smallest token on top of OpenZeppelin's abstract ERC20uRWA: allowlist mode, one owner
contract SampleURWA is ERC20uRWA, Ownable {
    constructor(address owner_) ERC20("Sample uRWA", "URWA") Ownable(owner_) {}

    function canTransact(address account) public view override returns (bool) {
        return getRestriction(account) == Restriction.ALLOWED;
    }

    function setAllowed(address account, bool allowed) external onlyOwner {
        if (allowed) _allowUser(account);
        else _resetUser(account);
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }

    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }

    function _checkEnforcer(address, address, uint256) internal view override onlyOwner {}

    function _checkFreezer(address, uint256) internal view override onlyOwner {}
}
