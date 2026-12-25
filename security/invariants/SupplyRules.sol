// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {MintAdapter} from "../adapters/MintAdapter.sol";

/// @title SupplyRules
/// @notice Supply equals the sum of amounts signed by the auditor, each used once
abstract contract SupplyRules is MintAdapter {
    uint256 internal auditorKey;
    uint256 internal strangerKey;
    uint256 internal attested;
    uint256 internal nextNonce;

    struct Used {
        uint256 amount;
        uint256 nonce;
        uint64 end;
        bytes signature;
    }

    Used[] internal used;

    function setUp() public virtual {
        vm.warp(1_800_000_000);
        (, auditorKey) = makeAddrAndKey("auditor");
        (, strangerKey) = makeAddrAndKey("stranger");
        deployMinter(vm.addr(auditorKey));
        bytes4[] memory actions = new bytes4[](3);
        actions[0] = this.act_mint.selector;
        actions[1] = this.act_forge.selector;
        actions[2] = this.act_replay.selector;
        targetSelector(FuzzSelector({addr: address(this), selectors: actions}));
        targetContract(address(this));
    }

    function act_mint(uint256 amount) public {
        amount = bound(amount, 1, 1e24);
        uint64 end = uint64(block.timestamp + 1 hours);
        uint256 nonce = nextNonce++;
        bytes memory signature = signMint(auditorKey, amount, nonce, end);
        if (!submitMint(amount, nonce, end, signature)) return;
        attested += amount;
        used.push(Used(amount, nonce, end, signature));
    }

    function act_forge(uint256 amount) public {
        amount = bound(amount, 1, 1e24);
        uint64 end = uint64(block.timestamp + 1 hours);
        submitMint(amount, nextNonce, end, signMint(strangerKey, amount, nextNonce, end));
    }

    function act_replay(uint256 seed) public {
        if (used.length == 0) return;
        Used memory old = used[seed % used.length];
        submitMint(old.amount, old.nonce, old.end, old.signature);
    }

    /// @dev Proves that the actions reach the contract
    function test_actionsReachTheContract() public {
        act_mint(1);
        assertEq(mintedSupply(), 1, "a plain mint did not work");
    }

    function invariant_supplyIsAttested() public view {
        assertEq(mintedSupply(), attested, "supply differs from the signed amounts");
    }
}
