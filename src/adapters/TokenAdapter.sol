// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {CommonBase} from "forge-std/Base.sol";
import {StdCheats} from "forge-std/StdCheats.sol";

enum Outcome {
    Done,
    Refused,
    NotSupported
}

/// @dev Where a step comes from: the text of the standard, this sample only, or nowhere
enum Origin {
    Standard,
    Sample,
    Absent
}

enum Step {
    Deploy,
    Admit,
    AdmitUntil,
    Revoke,
    Mint,
    Burn,
    Transfer,
    Freeze,
    Seize,
    ReplaceWallet,
    Pause,
    // The rule that accounts without admission are refused
    Restrict
}

/// @title TokenAdapter
/// @notice One set of steps for every permissioned token
/// @dev Inherit it in a test. A step sends real calls as the right account and never reverts itself.
abstract contract TokenAdapter is CommonBase, StdCheats {
    /// @notice Holds every privileged role of the token
    address internal issuer = makeAddr("issuer");
    /// @notice Receives seized tokens; admitted like an investor
    address internal authority = makeAddr("authority");

    /// @notice Address of the token, set by deploy
    address internal token;

    /// @notice Revert data of the last refused step
    bytes internal refusal;
    /// @notice Account that sent the last step
    address internal lastSender;
    /// @notice Gas of all transactions sent since the last reset
    uint256 internal gasSpent;

    /// @notice Column title
    function title() public pure virtual returns (string memory);
    function origin(Step step) public pure virtual returns (Origin);

    /// @notice Contracts deployed once and reused by every token of this kind
    function deployShared() public virtual;
    function deploy() public virtual;
    function admit(address account) public virtual returns (Outcome);
    function admitUntil(address account, uint64 end) public virtual returns (Outcome);
    function revoke(address account) public virtual returns (Outcome);
    function mint(address to, uint256 amount) public virtual returns (Outcome);
    function burn(address from, uint256 amount) public virtual returns (Outcome);
    /// @notice Freeze `amount` more tokens of an account
    function freeze(address account, uint256 amount) public virtual returns (Outcome);
    /// @notice Move tokens without the holder's signature
    function seize(address from, address to, uint256 amount) public virtual returns (Outcome);
    /// @notice Move everything of one owner from a lost wallet to a new one
    function replaceWallet(address lost, address fresh) public virtual returns (Outcome);
    function pause() public virtual returns (Outcome);
    function unpause() public virtual returns (Outcome);
    function isAdmitted(address account) public view virtual returns (bool);
    function frozenOf(address account) public view virtual returns (uint256);

    function transfer(address from, address to, uint256 amount) public returns (Outcome) {
        return _send(from, token, abi.encodeWithSignature("transfer(address,uint256)", to, amount));
    }

    function approve(address holder, address spender, uint256 amount) public returns (Outcome) {
        return _send(holder, token, abi.encodeWithSignature("approve(address,uint256)", spender, amount));
    }

    function transferFrom(address spender, address from, address to, uint256 amount) public returns (Outcome) {
        return _send(spender, token, abi.encodeWithSignature("transferFrom(address,address,uint256)", from, to, amount));
    }

    function balanceOf(address account) public view returns (uint256) {
        return _uint(token, abi.encodeWithSignature("balanceOf(address)", account));
    }

    function totalSupply() public view returns (uint256) {
        return _uint(token, abi.encodeWithSignature("totalSupply()"));
    }

    /// @dev One transaction. A single false word counts as a refusal, as in ERC-20.
    function _send(address from, address to, bytes memory data) internal returns (Outcome) {
        require(to.code.length != 0, "no contract at the called address");
        lastSender = from;
        vm.prank(from);
        (bool ok, bytes memory ret) = to.call(data);
        gasSpent += vm.lastCallGas().gasTotalUsed;
        if (ok && !(ret.length == 32 && abi.decode(ret, (uint256)) == 0)) return Outcome.Done;
        refusal = ok ? bytes("returned false") : ret;
        return Outcome.Refused;
    }

    /// @dev For set-up calls that have to succeed
    function _must(address from, address to, bytes memory data) internal {
        require(to.code.length != 0, "no contract at the called address");
        vm.prank(from);
        (bool ok,) = to.call(data);
        gasSpent += vm.lastCallGas().gasTotalUsed;
        require(ok, "set-up call failed");
    }

    /// @dev Deploy bytecode built by scripts/deps.sh
    function _create(string memory sample, string memory name, bytes memory args) internal returns (address) {
        string memory path = string.concat(".deps/build/", sample, "/out/", name, ".sol/", name, ".json");
        return _createCode(abi.encodePacked(vm.getCode(path), args));
    }

    /// @dev Forge runs each create as its own transaction and adds the price of the CREATE opcode around it:
    ///      32000 gas and 2 per word of code. The opcodes between the two readings cost 29.
    ///      The rest is what a deployment transaction pays.
    function _createCode(bytes memory code) internal returns (address created) {
        uint256 spent = gasleft();
        assembly {
            created := create(0, add(code, 0x20), mload(code))
        }
        spent -= gasleft();
        gasSpent += spent - 32_029 - 2 * ((code.length + 31) / 32);
        require(created != address(0) && created.code.length != 0, "deployment failed");
    }

    function _uint(address to, bytes memory data) internal view returns (uint256) {
        (bool ok, bytes memory ret) = to.staticcall(data);
        require(ok && ret.length >= 32, "view call failed");
        return abi.decode(ret, (uint256));
    }
}
