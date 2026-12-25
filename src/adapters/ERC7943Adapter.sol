// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {TokenAdapter, Outcome} from "./TokenAdapter.sol";

/// @notice Steps defined by ERC-7943 itself, shared by its samples
abstract contract ERC7943Adapter is TokenAdapter {
    function freeze(address account, uint256 amount) public override returns (Outcome) {
        uint256 total = frozenOf(account) + amount;
        return _send(issuer, token, abi.encodeWithSignature("setFrozenTokens(address,uint256)", account, total));
    }

    function seize(address from, address to, uint256 amount) public override returns (Outcome) {
        return
            _send(issuer, token, abi.encodeWithSignature("forcedTransfer(address,address,uint256)", from, to, amount));
    }

    function isAdmitted(address account) public view override returns (bool) {
        return _uint(token, abi.encodeWithSignature("canReceive(address)", account)) == 1;
    }

    function frozenOf(address account) public view override returns (uint256) {
        return _uint(token, abi.encodeWithSignature("getFrozenTokens(address)", account));
    }

    /// @dev Not in ERC-7943: https://eips.ethereum.org/EIPS/eip-7943#specification
    function replaceWallet(address, address) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    function deployShared() public pure override {}
}
