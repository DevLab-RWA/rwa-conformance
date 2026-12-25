// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

/// @notice Holder that claims again as soon as the money arrives
contract GreedyHolder {
    address private target;
    bytes private data;

    function prepare(address target_, bytes calldata data_) external {
        target = target_;
        data = data_;
    }

    function again() external returns (bool ok) {
        (ok,) = target.call(data);
    }
}
