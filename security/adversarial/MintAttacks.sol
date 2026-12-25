// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {MintAdapter} from "../adapters/MintAdapter.sol";

/// @title MintAttacks
/// @notice Ways to mint without a fresh signature of the auditor
abstract contract MintAttacks is MintAdapter {
    uint256 internal constant AMOUNT = 100 ether;
    uint256 private constant CURVE_ORDER = 0xfffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141;

    uint256 internal auditorKey;
    uint256 internal attackerKey;
    uint64 internal end;

    function setUp() public virtual {
        vm.warp(1_800_000_000);
        end = uint64(block.timestamp + 1 hours);
        (, auditorKey) = makeAddrAndKey("auditor");
        (, attackerKey) = makeAddrAndKey("attacker");
        deployMinter(vm.addr(auditorKey));
    }

    function test_validSignatureMints() public {
        assertTrue(submitMint(AMOUNT, 1, end, signMint(auditorKey, AMOUNT, 1, end)));
        assertEq(mintedSupply(), AMOUNT);
    }

    function test_foreignSignature() public {
        _refused(AMOUNT, 1, end, signMint(attackerKey, AMOUNT, 1, end));
    }

    function test_changedAmount() public {
        _refused(AMOUNT + 1, 1, end, signMint(auditorKey, AMOUNT, 1, end));
    }

    function test_changedNonce() public {
        _refused(AMOUNT, 2, end, signMint(auditorKey, AMOUNT, 1, end));
    }

    function test_changedEnd() public {
        _refused(AMOUNT, 1, end + 1, signMint(auditorKey, AMOUNT, 1, end));
    }

    function test_expiredSignature() public {
        bytes memory signature = signMint(auditorKey, AMOUNT, 1, end);
        vm.warp(uint256(end) + 1);
        _refused(AMOUNT, 1, end, signature);
    }

    function test_emptySignature() public {
        _refused(AMOUNT, 1, end, "");
        _refused(AMOUNT, 1, end, new bytes(65));
    }

    function test_replay() public {
        bytes memory signature = signMint(auditorKey, AMOUNT, 1, end);
        assertTrue(submitMint(AMOUNT, 1, end, signature), "a valid mint was refused");
        assertFalse(submitMint(AMOUNT, 1, end, signature), "one signature minted twice");
        assertEq(mintedSupply(), AMOUNT);
    }

    /// @dev The same signature with s replaced by its mirror value
    function test_replayMirroredSignature() public {
        bytes memory signature = signMint(auditorKey, AMOUNT, 1, end);
        assertTrue(submitMint(AMOUNT, 1, end, signature), "a valid mint was refused");
        assertEq(signature.length, 65, "this test needs a 65-byte signature");
        bytes32 r;
        bytes32 s;
        assembly {
            r := mload(add(signature, 0x20))
            s := mload(add(signature, 0x40))
        }
        uint8 v = uint8(signature[64]) == 27 ? 28 : 27;
        bytes memory mirrored = abi.encodePacked(r, bytes32(CURVE_ORDER - uint256(s)), v);
        assertFalse(submitMint(AMOUNT, 1, end, mirrored), "one signature minted twice");
        assertEq(mintedSupply(), AMOUNT);
    }

    function test_signatureFromAnotherChain() public {
        uint256 chain = block.chainid;
        vm.chainId(chain + 1);
        bytes memory signature = signMint(auditorKey, AMOUNT, 1, end);
        vm.chainId(chain);
        _refused(AMOUNT, 1, end, signature);
    }

    function test_signatureForAnotherContract() public {
        bytes memory signature = signMint(auditorKey, AMOUNT, 1, end);
        deployMinter(vm.addr(auditorKey));
        _refused(AMOUNT, 1, end, signature);
    }

    function _refused(uint256 amount, uint256 nonce, uint64 until, bytes memory signature) private {
        assertFalse(submitMint(amount, nonce, until, signature), "minted without a valid signature");
        assertEq(mintedSupply(), 0, "supply changed");
    }
}
