// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";

/// @notice Connects a contract that mints against an auditor's signature
abstract contract MintAdapter is Test {
    /// @dev Every call deploys a new contract that trusts `auditor`
    function deployMinter(address auditor) public virtual;

    /// @notice Sign a mint for the current contract and chain
    function signMint(uint256 key, uint256 amount, uint256 nonce, uint64 end) public view virtual returns (bytes memory);

    /// @return ok False when the contract refused
    function submitMint(uint256 amount, uint256 nonce, uint64 end, bytes memory signature)
        public
        virtual
        returns (bool ok);

    function mintedSupply() public view virtual returns (uint256);
}
