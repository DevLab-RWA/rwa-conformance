// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {TokenAdapter, Outcome, Origin, Step} from "./TokenAdapter.sol";

/// @notice ERC1400HoldableToken from UniversalToken with its ERC1400TokensValidator
/// @dev ERC-1400 is a family of drafts kept in GitHub issues. ERC-1594 defines issue and redeem, and ERC-1410
///      operator transfers. Admission, holds and pause come from the sample's validator.
///      https://github.com/ethereum/EIPs/issues/1594
///      https://github.com/ethereum/EIPs/issues/1410
///      https://github.com/ethereum/EIPs/issues/1644
abstract contract ERC1400Adapter is TokenAdapter {
    address private constant ERC1820 = 0x1820a4B7618BdE71Dce8cdc73aAB6C95905faD24;
    bytes32 private constant PARTITION = "default";

    address private validator;
    uint256 private holds;

    function title() public pure override returns (string memory) {
        return "ERC-1400, UniversalToken";
    }

    function origin(Step step) public pure override returns (Origin) {
        if (step == Step.AdmitUntil || step == Step.ReplaceWallet) return Origin.Absent;
        if (
            step == Step.Admit || step == Step.Revoke || step == Step.Restrict || step == Step.Freeze
                || step == Step.Pause
        ) return Origin.Sample;
        return Origin.Standard;
    }

    function deployShared() public override {
        // The registry already exists on public networks, so it is not part of the deployment
        vm.etch(ERC1820, vm.getDeployedCode(".deps/build/erc1820/out/ERC1820Registry.sol/ERC1820Registry.json"));
        validator = _create("erc1400-universal-token", "ERC1400TokensValidator", "");
    }

    function deploy() public override {
        address[] memory controllers = new address[](1);
        controllers[0] = issuer;
        bytes32[] memory partitions = new bytes32[](1);
        partitions[0] = PARTITION;
        token = _create(
            "erc1400-universal-token",
            "ERC1400HoldableToken",
            abi.encode("Sample", "SMPL", uint256(1), controllers, partitions, validator, issuer)
        );
    }

    function admit(address account) public override returns (Outcome) {
        return _send(issuer, validator, abi.encodeWithSignature("addAllowlisted(address,address)", token, account));
    }

    function revoke(address account) public override returns (Outcome) {
        return _send(issuer, validator, abi.encodeWithSignature("removeAllowlisted(address,address)", token, account));
    }

    function mint(address to, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("issue(address,uint256,bytes)", to, amount, ""));
    }

    function burn(address from, uint256 amount) public override returns (Outcome) {
        return _send(from, token, abi.encodeWithSignature("redeem(uint256,bytes)", amount, ""));
    }

    /// @dev A hold without expiry; it names the authority as payee and the issuer as notary
    function freeze(address account, uint256 amount) public override returns (Outcome) {
        return _send(
            issuer,
            validator,
            abi.encodeWithSignature(
                "holdFrom(address,bytes32,address,address,address,bytes32,uint256,uint256,bytes32,bytes)",
                token,
                bytes32(++holds),
                account,
                authority,
                issuer,
                PARTITION,
                amount,
                0,
                bytes32(0),
                ""
            )
        );
    }

    /// @dev Held tokens move only when payee and amount equal those of the hold
    function seize(address from, address to, uint256 amount) public override returns (Outcome) {
        return _send(
            issuer,
            token,
            abi.encodeWithSignature(
                "operatorTransferByPartition(bytes32,address,address,uint256,bytes,bytes)",
                PARTITION,
                from,
                to,
                amount,
                "",
                ""
            )
        );
    }

    function pause() public override returns (Outcome) {
        return _send(issuer, validator, abi.encodeWithSignature("pause(address)", token));
    }

    function unpause() public override returns (Outcome) {
        return _send(issuer, validator, abi.encodeWithSignature("unpause(address)", token));
    }

    function isAdmitted(address account) public view override returns (bool) {
        return _uint(validator, abi.encodeWithSignature("isAllowlisted(address,address)", token, account)) == 1;
    }

    function frozenOf(address account) public view override returns (uint256) {
        return _uint(validator, abi.encodeWithSignature("balanceOnHold(address,address)", token, account));
    }

    /// @dev The drafts have no admission term: https://github.com/ethereum/EIPs/issues/1594
    function admitUntil(address, uint64) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    /// @dev Only a general controller transfer: https://github.com/ethereum/EIPs/issues/1644
    function replaceWallet(address, address) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }
}
