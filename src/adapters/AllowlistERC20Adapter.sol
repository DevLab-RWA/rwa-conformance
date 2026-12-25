// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {TokenAdapter, Outcome, Origin, Step} from "./TokenAdapter.sol";
import {AllowlistERC20} from "../samples/AllowlistERC20.sol";

/// @notice ERC-20 with an allowlist, from src/samples
abstract contract AllowlistERC20Adapter is TokenAdapter {
    function title() public pure override returns (string memory) {
        return "ERC-20 with an allowlist";
    }

    function origin(Step step) public pure override returns (Origin) {
        if (step == Step.Deploy || step == Step.Transfer) return Origin.Standard;
        if (
            step == Step.Admit || step == Step.Revoke || step == Step.Restrict || step == Step.Mint || step == Step.Burn
        ) return Origin.Sample;
        return Origin.Absent;
    }

    function deploy() public override {
        token = _createCode(abi.encodePacked(_code(), abi.encode(issuer)));
    }

    function _code() internal pure virtual returns (bytes memory) {
        return type(AllowlistERC20).creationCode;
    }

    function admit(address account) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(AllowlistERC20.setAllowed, (account, true)));
    }

    function revoke(address account) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(AllowlistERC20.setAllowed, (account, false)));
    }

    function mint(address to, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(AllowlistERC20.mint, (to, amount)));
    }

    function burn(address from, uint256 amount) public override returns (Outcome) {
        return _send(from, token, abi.encodeCall(AllowlistERC20.burn, (amount)));
    }

    function isAdmitted(address account) public view override returns (bool) {
        return AllowlistERC20(token).allowed(account);
    }

    /// @dev Not in ERC-20: https://eips.ethereum.org/EIPS/eip-20#specification
    function admitUntil(address, uint64) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Not in ERC-20: https://eips.ethereum.org/EIPS/eip-20#specification
    function freeze(address, uint256) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Not in ERC-20: https://eips.ethereum.org/EIPS/eip-20#specification
    function seize(address, address, uint256) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Not in ERC-20: https://eips.ethereum.org/EIPS/eip-20#specification
    function replaceWallet(address, address) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Not in ERC-20: https://eips.ethereum.org/EIPS/eip-20#specification
    function pause() public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Not in ERC-20: https://eips.ethereum.org/EIPS/eip-20#specification
    function unpause() public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    function frozenOf(address) public pure override returns (uint256) {
        return 0;
    }

    function deployShared() public pure override {}
}
