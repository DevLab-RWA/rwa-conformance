// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {MintAdapter} from "../../security/adapters/MintAdapter.sol";
import {PayoutAdapter} from "../../security/adapters/PayoutAdapter.sol";
import {RedemptionAdapter} from "../../security/adapters/RedemptionAdapter.sol";
import {IncomeAdapter} from "../../security/adapters/IncomeAdapter.sol";
import {PayoutToken} from "../../security/helpers/PayoutToken.sol";
import {AttestedMinter} from "../../src/samples/AttestedMinter.sol";
import {RedemptionDesk} from "../../src/samples/RedemptionDesk.sol";
import {IncomePool} from "../../src/samples/IncomePool.sol";
import {IERC20} from "../../src/samples/IERC20.sol";

abstract contract AttestedMinterAdapter is MintAdapter {
    AttestedMinter internal minter;

    function _newMinter(address auditor) internal virtual returns (AttestedMinter) {
        return new AttestedMinter(auditor);
    }

    function deployMinter(address auditor) public override {
        minter = _newMinter(auditor);
    }

    function signMint(uint256 key, uint256 amount, uint256 nonce, uint64 end)
        public
        view
        override
        returns (bytes memory)
    {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(key, minter.digest(amount, nonce, end));
        return abi.encodePacked(r, s, v);
    }

    function submitMint(uint256 amount, uint256 nonce, uint64 end, bytes memory signature)
        public
        override
        returns (bool ok)
    {
        (ok,) = address(minter).call(abi.encodeCall(AttestedMinter.mint, (amount, nonce, end, signature)));
    }

    function mintedSupply() public view override returns (uint256) {
        return minter.supply();
    }
}

abstract contract RedemptionDeskAdapter is RedemptionAdapter {
    address internal deskOwner = makeAddr("desk owner");
    PayoutToken internal redeemable;
    RedemptionDesk internal desk;

    function _newDesk(IERC20 token, IERC20 currency) internal virtual returns (RedemptionDesk) {
        return new RedemptionDesk(deskOwner, token, currency);
    }

    function deployRedemption(address[2] memory holders) public override {
        redeemable = new PayoutToken();
        desk = _newDesk(IERC20(address(redeemable)), IERC20(address(payout)));
        for (uint256 i; i < 2; ++i) {
            redeemable.mint(holders[i], 1_000_000 ether);
            vm.prank(holders[i]);
            redeemable.approve(address(desk), type(uint256).max);
        }
        payout.mint(deskOwner, type(uint128).max);
        vm.prank(deskOwner);
        payout.approve(address(desk), type(uint256).max);
    }

    function request(address holder, uint256 amount) public override returns (bool ok, uint256 id) {
        bytes memory ret;
        (ok, ret) = _call(holder, abi.encodeCall(RedemptionDesk.request, (amount)));
        if (ok) id = abi.decode(ret, (uint256));
    }

    function cancel(address caller, uint256 id) public override returns (bool ok) {
        (ok,) = _call(caller, abi.encodeCall(RedemptionDesk.cancel, (id)));
    }

    function pricer() public view override returns (address) {
        return deskOwner;
    }

    function publishPrice(address caller, uint256 price) public override returns (bool ok) {
        (ok,) = _call(caller, abi.encodeCall(RedemptionDesk.publishPrice, (price)));
    }

    function settle(uint256 id) public override returns (bool ok) {
        (ok,) = _call(deskOwner, abi.encodeCall(RedemptionDesk.settle, (id)));
    }

    function claim(uint256 id) public override returns (bool ok) {
        (ok,) = _call(makeAddr("anyone"), abi.encodeCall(RedemptionDesk.claim, (id)));
    }

    function priceScale() public pure override returns (uint256) {
        return 1e18;
    }

    function redeemableBalance(address account) public view override returns (uint256) {
        return redeemable.balanceOf(account);
    }

    function custody() public view override returns (address) {
        return address(desk);
    }

    function _call(address from, bytes memory data) private returns (bool ok, bytes memory ret) {
        vm.prank(from);
        (ok, ret) = address(desk).call(data);
    }
}

abstract contract IncomePoolAdapter is IncomeAdapter {
    address internal poolOwner = makeAddr("pool owner");
    IncomePool internal pool;

    function _newPool(IERC20 currency) internal virtual returns (IncomePool) {
        return new IncomePool(poolOwner, currency);
    }

    function deployIncome() public override {
        pool = _newPool(IERC20(address(payout)));
        payout.mint(poolOwner, type(uint128).max);
        vm.prank(poolOwner);
        payout.approve(address(pool), type(uint256).max);
    }

    function payer() public view override returns (address) {
        return poolOwner;
    }

    function open(address caller, address[2] memory holders, uint256[2] memory amounts, uint64 end)
        public
        override
        returns (bool ok, uint256 id)
    {
        address[] memory list = new address[](2);
        uint256[] memory sums = new uint256[](2);
        (list[0], list[1], sums[0], sums[1]) = (holders[0], holders[1], amounts[0], amounts[1]);
        vm.prank(caller);
        bytes memory ret;
        (ok, ret) = address(pool).call(abi.encodeCall(IncomePool.open, (list, sums, end)));
        if (ok) id = abi.decode(ret, (uint256));
    }

    function claim(uint256 id, address holder) public override returns (bool ok) {
        (ok,) = address(pool).call(abi.encodeCall(IncomePool.claim, (id, holder)));
    }

    function reclaim(uint256 id) public override returns (bool ok) {
        vm.prank(poolOwner);
        (ok,) = address(pool).call(abi.encodeCall(IncomePool.reclaim, (id)));
    }

    function custody() public view override returns (address) {
        return address(pool);
    }

    function treasury() public view override returns (address) {
        return poolOwner;
    }
}

abstract contract DeskPayoutAdapter is PayoutAdapter {
    address internal deskOwner = makeAddr("desk owner");
    PayoutToken internal redeemable;
    RedemptionDesk internal desk;

    function deployPayout() public override {
        redeemable = new PayoutToken();
        desk = new RedemptionDesk(deskOwner, IERC20(address(redeemable)), IERC20(address(payout)));
        vm.prank(deskOwner);
        payout.approve(address(desk), type(uint256).max);
    }

    function openClaim(address holder, uint256 amount) public override returns (uint256 id) {
        redeemable.mint(holder, amount);
        payout.mint(deskOwner, amount);
        vm.startPrank(holder);
        redeemable.approve(address(desk), amount);
        id = desk.request(amount);
        vm.stopPrank();
        vm.startPrank(deskOwner);
        desk.publishPrice(1e18);
        desk.settle(id);
        vm.stopPrank();
    }

    function claimCall(uint256 id) public view override returns (address, bytes memory) {
        return (address(desk), abi.encodeCall(RedemptionDesk.claim, (id)));
    }
}

abstract contract PoolPayoutAdapter is PayoutAdapter {
    address internal poolOwner = makeAddr("pool owner");
    IncomePool internal pool;
    mapping(uint256 id => address) private holderOf;

    function _newPool(IERC20 currency) internal virtual returns (IncomePool) {
        return new IncomePool(poolOwner, currency);
    }

    function deployPayout() public override {
        pool = _newPool(IERC20(address(payout)));
        vm.prank(poolOwner);
        payout.approve(address(pool), type(uint256).max);
    }

    function openClaim(address holder, uint256 amount) public override returns (uint256 id) {
        address[] memory list = new address[](1);
        uint256[] memory sums = new uint256[](1);
        (list[0], sums[0]) = (holder, amount);
        payout.mint(poolOwner, amount);
        vm.prank(poolOwner);
        id = pool.open(list, sums, uint64(block.timestamp + 30 days));
        holderOf[id] = holder;
    }

    function claimCall(uint256 id) public view override returns (address, bytes memory) {
        return (address(pool), abi.encodeCall(IncomePool.claim, (id, holderOf[id])));
    }
}
