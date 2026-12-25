// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Outcome, Origin, Step} from "./TokenAdapter.sol";
import {ERC7943Adapter} from "./ERC7943Adapter.sol";

/// @notice RWAToken from rwa-platform-evm with its ComplianceRegistry
/// @dev The issuer stands in for SupplyController, so mint and burn show the rules of the token alone.
///      In the platform SupplyController mints only to the vault, against an auditor's signature.
///      Admission, expiry, mint, burn and pause belong to the sample: ERC-7943 defines no functions for them.
///      https://eips.ethereum.org/EIPS/eip-7943#specification
abstract contract ERC7943DevLabAdapter is ERC7943Adapter {
    uint8 private constant ALLOWED = 1;
    uint8 private constant BLOCKED = 2;

    address private registry;

    function title() public pure override returns (string memory) {
        return "ERC-7943, DevLab RWA Platform";
    }

    function origin(Step step) public pure override returns (Origin) {
        if (step == Step.ReplaceWallet) return Origin.Absent;
        if (
            step == Step.Deploy || step == Step.Transfer || step == Step.Restrict || step == Step.Freeze
                || step == Step.Seize
        ) return Origin.Standard;
        return Origin.Sample;
    }

    function deploy() public override {
        registry = _create("erc7943-devlab", "ComplianceRegistry", abi.encode(uint48(0), issuer, issuer));
        token =
            _create("erc7943-devlab", "RWAToken", abi.encode("Sample", "SMPL", uint8(18), registry, issuer, uint48(0)));
        _must(address(this), token, abi.encodeWithSignature("setSupplyController(address)", issuer));
    }

    function admit(address account) public override returns (Outcome) {
        return _setStatus(account, ALLOWED, 0);
    }

    function admitUntil(address account, uint64 end) public override returns (Outcome) {
        return _setStatus(account, ALLOWED, end);
    }

    function revoke(address account) public override returns (Outcome) {
        return _setStatus(account, BLOCKED, 0);
    }

    function mint(address to, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("controllerMint(address,uint256)", to, amount));
    }

    function burn(address from, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("controllerBurn(address,uint256)", from, amount));
    }

    function pause() public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("pause()"));
    }

    function unpause() public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("unpause()"));
    }

    function _setStatus(address account, uint8 status, uint64 end) private returns (Outcome) {
        return _send(issuer, registry, abi.encodeWithSignature("setStatus(address,uint8,uint64)", account, status, end));
    }
}
