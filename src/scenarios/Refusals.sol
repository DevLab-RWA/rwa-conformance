// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

/// @notice Turns revert data into text for the report
library Refusals {
    error UnknownRefusal(bytes data);

    function text(bytes memory data) internal pure returns (string memory) {
        if (data.length < 4) revert UnknownRefusal(data);
        bytes4 selector = bytes4(data);
        if (selector == bytes4(keccak256("Error(string)"))) {
            bytes memory rest = new bytes(data.length - 4);
            for (uint256 i; i < rest.length; ++i) {
                rest[i] = data[i + 4];
            }
            return string.concat('"', abi.decode(rest, (string)), '"');
        }
        string[8] memory known = [
            "NotAllowed(address)",
            "SenderNotAllowed(address)",
            "RecipientNotAllowed(address)",
            "EnforcedPause()",
            "ERC20UserRestricted(address)",
            "ERC20InsufficientUnfrozenBalance(address,uint256,uint256)",
            "ERC7943InsufficientUnfrozenBalance(address,uint256,uint256)",
            "ERC7943CannotReceive(address)"
        ];
        for (uint256 i; i < known.length; ++i) {
            if (selector == bytes4(keccak256(bytes(known[i])))) return known[i];
        }
        revert UnknownRefusal(data);
    }
}
