// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

/// @title AttestedMinter
/// @notice Smallest supply that grows only against an auditor's EIP-712 signature. Not for production.
contract AttestedMinter {
    bytes32 private constant DOMAIN_TYPEHASH = keccak256("EIP712Domain(uint256 chainId,address verifyingContract)");
    bytes32 private constant MINT_TYPEHASH = keccak256("Mint(uint256 amount,uint256 nonce,uint64 end)");
    uint256 private constant HALF_ORDER = 0x7fffffffffffffffffffffffffffffff5d576e7357a4501ddfe92f46681b20a0;

    address public immutable auditor;
    uint256 public supply;
    mapping(uint256 nonce => bool) public used;

    event Minted(uint256 amount, uint256 indexed nonce);

    error Expired(uint64 end);
    error NonceUsed(uint256 nonce);
    error BadSignature();

    constructor(address auditor_) {
        auditor = auditor_;
    }

    function mint(uint256 amount, uint256 nonce, uint64 end, bytes calldata signature) external {
        if (block.timestamp > end) revert Expired(end);
        _useNonce(nonce);
        _checkSignature(digest(amount, nonce, end), signature);
        supply += amount;
        emit Minted(amount, nonce);
    }

    function digest(uint256 amount, uint256 nonce, uint64 end) public view returns (bytes32) {
        bytes32 domain = keccak256(abi.encode(DOMAIN_TYPEHASH, block.chainid, address(this)));
        return keccak256(abi.encodePacked("\x19\x01", domain, keccak256(abi.encode(MINT_TYPEHASH, amount, nonce, end))));
    }

    function _useNonce(uint256 nonce) internal virtual {
        if (used[nonce]) revert NonceUsed(nonce);
        used[nonce] = true;
    }

    function _checkSignature(bytes32 hash, bytes calldata signature) internal view virtual {
        if (signature.length != 65) revert BadSignature();
        bytes32 r = bytes32(signature[:32]);
        bytes32 s = bytes32(signature[32:64]);
        if (uint256(s) > HALF_ORDER) revert BadSignature();
        address signer = ecrecover(hash, uint8(signature[64]), r, s);
        if (signer == address(0) || signer != auditor) revert BadSignature();
    }
}
