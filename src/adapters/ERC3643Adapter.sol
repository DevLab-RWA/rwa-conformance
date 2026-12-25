// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {TokenAdapter, Outcome, Origin, Step} from "./TokenAdapter.sol";

/// @notice T-REX with its proxies, ONCHAINID and one required claim
abstract contract ERC3643Adapter is TokenAdapter {
    uint256 private constant KYC_TOPIC = uint256(keccak256("KYC"));
    uint16 private constant COUNTRY = 756;

    struct Version {
        uint8 major;
        uint8 minor;
        uint8 patch;
    }

    struct Implementations {
        address token;
        address topics;
        address identities;
        address identityStorage;
        address issuers;
        address compliance;
    }

    /// @dev Manages the identities of investors, as a service would
    address private identityService = makeAddr("identity service");
    address private implementations;
    address private identities;
    address private claimIssuer;
    address private identityAuthority;
    uint256 private claimKey;
    mapping(address account => address identity) private identityOf;

    function title() public pure override returns (string memory) {
        return "ERC-3643, T-REX";
    }

    function origin(Step step) public pure override returns (Origin) {
        return step == Step.AdmitUntil ? Origin.Absent : Origin.Standard;
    }

    function deploy() public override {
        address topics = _trex("ClaimTopicsRegistryProxy", abi.encode(implementations));
        address issuers = _trex("TrustedIssuersRegistryProxy", abi.encode(implementations));
        address identityStorage = _trex("IdentityRegistryStorageProxy", abi.encode(implementations));
        identities = _trex("IdentityRegistryProxy", abi.encode(implementations, issuers, topics, identityStorage));
        address compliance = _trex("ModularComplianceProxy", abi.encode(implementations));
        token = _trex(
            "TokenProxy", abi.encode(implementations, identities, compliance, "Sample", "SMPL", uint8(18), address(0))
        );

        (, claimKey) = makeAddrAndKey("claim issuer");
        claimIssuer = _create("onchain-id", "ClaimIssuer", abi.encode(vm.addr(claimKey)));
        _must(vm.addr(claimKey), claimIssuer, _addKey(vm.addr(claimKey), 3));

        uint256[] memory list = new uint256[](1);
        list[0] = KYC_TOPIC;
        _must(address(this), topics, abi.encodeWithSignature("addClaimTopic(uint256)", KYC_TOPIC));
        _must(address(this), issuers, abi.encodeWithSignature("addTrustedIssuer(address,uint256[])", claimIssuer, list));
        _must(address(this), identityStorage, abi.encodeWithSignature("bindIdentityRegistry(address)", identities));
        _must(address(this), identities, abi.encodeWithSignature("addAgent(address)", token));
        _must(address(this), identities, abi.encodeWithSignature("addAgent(address)", issuer));
        _must(address(this), token, abi.encodeWithSignature("addAgent(address)", issuer));
        // A new T-REX token starts paused
        _must(issuer, token, abi.encodeWithSignature("unpause()"));
    }

    function admit(address account) public override returns (Outcome) {
        address identity = identityOf[account];
        if (identity == address(0)) {
            identity = _create("onchain-id", "IdentityProxy", abi.encode(identityAuthority, identityService));
            identityOf[account] = identity;
            bytes32 digest = keccak256(abi.encode(identity, KYC_TOPIC, bytes("")));
            (uint8 v, bytes32 r, bytes32 s) =
                vm.sign(claimKey, keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", digest)));
            _must(
                identityService,
                identity,
                abi.encodeWithSignature(
                    "addClaim(uint256,uint256,address,bytes,bytes,string)",
                    KYC_TOPIC,
                    1,
                    claimIssuer,
                    abi.encodePacked(r, s, v),
                    "",
                    ""
                )
            );
        }
        return _send(
            issuer,
            identities,
            abi.encodeWithSignature("registerIdentity(address,address,uint16)", account, identity, COUNTRY)
        );
    }

    function revoke(address account) public override returns (Outcome) {
        return _send(issuer, identities, abi.encodeWithSignature("deleteIdentity(address)", account));
    }

    function mint(address to, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("mint(address,uint256)", to, amount));
    }

    function burn(address from, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("burn(address,uint256)", from, amount));
    }

    function freeze(address account, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("freezePartialTokens(address,uint256)", account, amount));
    }

    function seize(address from, address to, uint256 amount) public override returns (Outcome) {
        return
            _send(issuer, token, abi.encodeWithSignature("forcedTransfer(address,address,uint256)", from, to, amount));
    }

    /// @dev The new wallet has to be a management key of the same identity first
    function replaceWallet(address lost, address fresh) public override returns (Outcome) {
        address identity = identityOf[lost];
        _must(identityService, identity, _addKey(fresh, 1));
        return _send(
            issuer, token, abi.encodeWithSignature("recoveryAddress(address,address,address)", lost, fresh, identity)
        );
    }

    function pause() public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("pause()"));
    }

    function unpause() public override returns (Outcome) {
        return _send(issuer, token, abi.encodeWithSignature("unpause()"));
    }

    function isAdmitted(address account) public view override returns (bool) {
        return _uint(identities, abi.encodeWithSignature("isVerified(address)", account)) == 1;
    }

    function frozenOf(address account) public view override returns (uint256) {
        return _uint(token, abi.encodeWithSignature("getFrozenTokens(address)", account));
    }

    function deployShared() public override {
        Implementations memory list = Implementations({
            token: _trex("Token", ""),
            topics: _trex("ClaimTopicsRegistry", ""),
            identities: _trex("IdentityRegistry", ""),
            identityStorage: _trex("IdentityRegistryStorage", ""),
            issuers: _trex("TrustedIssuersRegistry", ""),
            compliance: _trex("ModularCompliance", "")
        });
        implementations = _trex("TREXImplementationAuthority", abi.encode(true, address(0), address(0)));
        _must(
            address(this),
            implementations,
            abi.encodeWithSignature(
                "addAndUseTREXVersion((uint8,uint8,uint8),(address,address,address,address,address,address))",
                Version(4, 1, 3),
                list
            )
        );
        address identity = _create("onchain-id", "Identity", abi.encode(address(this), true));
        identityAuthority = _create("onchain-id", "ImplementationAuthority", abi.encode(identity));
    }

    function _trex(string memory name, bytes memory args) private returns (address) {
        return _create("erc3643-trex", name, args);
    }

    function _addKey(address key, uint256 purpose) private pure returns (bytes memory) {
        return abi.encodeWithSignature("addKey(bytes32,uint256,uint256)", keccak256(abi.encode(key)), purpose, 1);
    }

    /// @dev The registry stores no end date: https://eips.ethereum.org/EIPS/eip-3643#identity-registry-interface
    function admitUntil(address, uint64) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }
}
