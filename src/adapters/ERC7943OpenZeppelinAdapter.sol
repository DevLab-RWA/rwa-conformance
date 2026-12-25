// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Outcome, Origin, Step} from "./TokenAdapter.sol";
import {ERC7943Adapter} from "./ERC7943Adapter.sol";

/// @notice ERC20uRWA from OpenZeppelin Community Contracts, made concrete in samples/erc7943-openzeppelin
abstract contract ERC7943OpenZeppelinAdapter is ERC7943Adapter {
    function title() public pure override returns (string memory) {
        return "ERC-7943, OpenZeppelin";
    }

    function origin(Step step) public pure override returns (Origin) {
        if (step == Step.AdmitUntil || step == Step.ReplaceWallet || step == Step.Pause) return Origin.Absent;
        if (step == Step.Admit || step == Step.Revoke || step == Step.Mint || step == Step.Burn) return Origin.Sample;
        return Origin.Standard;
    }

    function deploy() public override {
        token = _create("erc7943-openzeppelin", "SampleURWA", abi.encode(issuer));
    }

    function admit(address account) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("setAllowed(address,bool)", account, true));
    }

    function revoke(address account) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("setAllowed(address,bool)", account, false));
    }

    function mint(address to, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("mint(address,uint256)", to, amount));
    }

    function burn(address from, uint256 amount) public override returns (Outcome) {
        return _send(from, token, abi.encodeWithSignature("burn(uint256)", amount));
    }

    /// @dev No function for admission or its term: https://eips.ethereum.org/EIPS/eip-7943#specification
    function admitUntil(address, uint64) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Named only as a possible extension: https://eips.ethereum.org/EIPS/eip-7943#extensibility
    function pause() public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Named only as a possible extension: https://eips.ethereum.org/EIPS/eip-7943#extensibility
    function unpause() public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }
}
