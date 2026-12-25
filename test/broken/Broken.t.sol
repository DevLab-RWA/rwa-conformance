// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {AccessAttacks} from "../../security/adversarial/AccessAttacks.sol";
import {MintAttacks} from "../../security/adversarial/MintAttacks.sol";
import {PayoutAttacks} from "../../security/adversarial/PayoutAttacks.sol";
import {IncomeRules} from "../../security/invariants/IncomeRules.sol";
import {RedemptionRules} from "../../security/invariants/RedemptionRules.sol";
import {SupplyRules} from "../../security/invariants/SupplyRules.sol";
import {TransferRules} from "../../security/invariants/TransferRules.sol";
import {AllowlistERC20Adapter} from "../../src/adapters/AllowlistERC20Adapter.sol";
import {Origin, Outcome, Step} from "../../src/adapters/TokenAdapter.sol";
import {AllowlistERC20} from "../../src/samples/AllowlistERC20.sol";
import {AttestedMinter} from "../../src/samples/AttestedMinter.sol";
import {IERC20} from "../../src/samples/IERC20.sol";
import {IncomePool} from "../../src/samples/IncomePool.sol";
import {RedemptionDesk} from "../../src/samples/RedemptionDesk.sol";
import {
    AttestedMinterAdapter,
    IncomePoolAdapter,
    PoolPayoutAdapter,
    RedemptionDeskAdapter
} from "../adapters/SampleAdapters.sol";

/// @dev Forgets to check the recipient
contract NoRecipientCheck is AllowlistERC20 {
    constructor(address owner_) AllowlistERC20(owner_) {}

    function _check(address from, address) internal view override {
        if (!allowed[from]) revert NotAllowed(from);
    }
}

/// @dev Lets anybody spend the tokens of others
contract IgnoresAllowance is AllowlistERC20 {
    constructor(address owner_) AllowlistERC20(owner_) {}

    function transferFrom(address from, address to, uint256 amount) external override returns (bool) {
        _transfer(from, to, amount);
        return true;
    }
}

/// @dev Anyone can mint
contract OpenMint is AllowlistERC20 {
    constructor(address owner_) AllowlistERC20(owner_) {}

    function mint(address to, uint256 amount) external override {
        totalSupply += amount;
        balanceOf[to] += amount;
    }
}

/// @dev Stores freezes and the pause but never looks at them
contract IgnoresFreezeAndPause is AllowlistERC20 {
    mapping(address account => uint256) public frozen;
    bool public paused;

    constructor(address owner_) AllowlistERC20(owner_) {}

    function setFrozen(address account, uint256 amount) external onlyOwner {
        frozen[account] = amount;
    }

    function setPaused(bool value) external onlyOwner {
        paused = value;
    }
}

/// @dev One signature works many times
contract ReusableNonce is AttestedMinter {
    constructor(address auditor_) AttestedMinter(auditor_) {}

    function _useNonce(uint256) internal override {}
}

/// @dev Accepts any signature
contract AnySigner is AttestedMinter {
    constructor(address auditor_) AttestedMinter(auditor_) {}

    function _checkSignature(bytes32, bytes calldata) internal view override {}
}

/// @dev Settles at the price that was already known at the request
contract KnownPrice is RedemptionDesk {
    constructor(address owner_, IERC20 token_, IERC20 currency_) RedemptionDesk(owner_, token_, currency_) {}

    function _roundFor() internal view override returns (uint256) {
        return prices.length - 1;
    }
}

/// @dev Lets only the holder claim, but pays before it writes the payment down
contract PaysFirst is IncomePool {
    constructor(address owner_, IERC20 currency_) IncomePool(owner_, currency_) {}

    function claim(uint256 id, address holder) external override {
        uint256 amount = due[id][holder];
        if (amount == 0 || msg.sender != holder) revert NothingDue(id, holder);
        if (!currency.transfer(holder, amount)) revert TransferFailed();
        due[id][holder] = 0;
        unclaimed[id] = unclaimed[id] > amount ? unclaimed[id] - amount : 0;
    }
}

/// @dev Never writes the payment down
contract PaysTwice is IncomePool {
    constructor(address owner_, IERC20 currency_) IncomePool(owner_, currency_) {}

    function claim(uint256 id, address holder) external override {
        if (!currency.transfer(holder, due[id][holder])) revert TransferFailed();
    }
}

contract BrokenTransferRules is TransferRules, AllowlistERC20Adapter {
    function _code() internal pure override returns (bytes memory) {
        return type(NoRecipientCheck).creationCode;
    }
}

contract BrokenFreezeAndPause is TransferRules {
    function title() public pure override returns (string memory) {
        return "Token that ignores freezes and the pause";
    }

    function origin(Step) public pure override returns (Origin) {
        return Origin.Sample;
    }

    function deployShared() public override {}

    function deploy() public override {
        token = address(new IgnoresFreezeAndPause(issuer));
    }

    function admit(address account) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(AllowlistERC20.setAllowed, (account, true)));
    }

    function admitUntil(address, uint64) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    function revoke(address account) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(AllowlistERC20.setAllowed, (account, false)));
    }

    function mint(address to, uint256 amount) public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(AllowlistERC20.mint, (to, amount)));
    }

    function burn(address from, uint256 amount) public override returns (Outcome) {
        return _send(from, token, abi.encodeCall(AllowlistERC20.burn, (amount)));
    }

    function freeze(address account, uint256 amount) public override returns (Outcome) {
        uint256 total = frozenOf(account) + amount;
        return _send(issuer, token, abi.encodeCall(IgnoresFreezeAndPause.setFrozen, (account, total)));
    }

    function seize(address, address, uint256) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    function replaceWallet(address, address) public pure override returns (Outcome) {
        return Outcome.NotSupported;
    }

    function pause() public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(IgnoresFreezeAndPause.setPaused, (true)));
    }

    function unpause() public override returns (Outcome) {
        return _send(issuer, token, abi.encodeCall(IgnoresFreezeAndPause.setPaused, (false)));
    }

    function isAdmitted(address account) public view override returns (bool) {
        return AllowlistERC20(token).allowed(account);
    }

    function frozenOf(address account) public view override returns (uint256) {
        return IgnoresFreezeAndPause(token).frozen(account);
    }
}

contract BrokenAccessAttacks is AccessAttacks, AllowlistERC20Adapter {
    function _code() internal pure override returns (bytes memory) {
        return type(OpenMint).creationCode;
    }
}

contract BrokenAllowance is AccessAttacks, AllowlistERC20Adapter {
    function _code() internal pure override returns (bytes memory) {
        return type(IgnoresAllowance).creationCode;
    }
}

contract BrokenSupplyRules is SupplyRules, AttestedMinterAdapter {
    function _newMinter(address auditor) internal override returns (AttestedMinter) {
        return new ReusableNonce(auditor);
    }
}

contract BrokenMintAttacks is MintAttacks, AttestedMinterAdapter {
    function _newMinter(address auditor) internal override returns (AttestedMinter) {
        return new AnySigner(auditor);
    }
}

contract BrokenRedemptionRules is RedemptionRules, RedemptionDeskAdapter {
    function _newDesk(IERC20 token, IERC20 currency) internal override returns (RedemptionDesk) {
        return new KnownPrice(deskOwner, token, currency);
    }
}

contract BrokenIncomeRules is IncomeRules, IncomePoolAdapter {
    function _newPool(IERC20 currency) internal override returns (IncomePool) {
        return new PaysTwice(poolOwner, currency);
    }
}

contract BrokenPayoutAttacks is PayoutAttacks, PoolPayoutAdapter {
    function _newPool(IERC20 currency) internal override returns (IncomePool) {
        return new PaysFirst(poolOwner, currency);
    }
}
