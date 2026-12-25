// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {console} from "forge-std/console.sol";
import {Outcome} from "../adapters/TokenAdapter.sol";
import {Scenarios} from "./Scenarios.sol";

/// @title GasCosts
/// @notice Gas of whole transactions, one step at a time, for any token behind a TokenAdapter
abstract contract GasCosts is Scenarios {
    function test_gas01_deployShared() public {
        gasSpent = 0;
        deployShared();
        Outcome outcome = gasSpent == 0 ? Outcome.NotSupported : Outcome.Done;
        _cost("01", "Deploy the contracts that all tokens share, once", outcome);
    }

    function test_gas02_deploy() public {
        gasSpent = 0;
        deploy();
        _cost("02", "Deploy one token with its own contracts", Outcome.Done);
    }

    function test_gas03_admit() public {
        gasSpent = 0;
        _cost("03", "Admit a new investor (RESTRICT)", admit(stranger));
    }

    function test_gas04_admitAgain() public {
        _done(revoke(bob));
        gasSpent = 0;
        _cost("04", "Admit the same investor again", admit(bob));
    }

    function test_gas05_revoke() public {
        gasSpent = 0;
        _cost("05", "Revoke an admission (RESTRICT)", revoke(alice));
    }

    function test_gas06_mint() public {
        gasSpent = 0;
        _cost("06", "Mint to an address without tokens", mint(bob, 1 ether));
    }

    function test_gas07_burn() public {
        gasSpent = 0;
        _cost("07", "Burn part of a balance", burn(alice, 1 ether));
    }

    function test_gas08_transferToNewHolder() public {
        gasSpent = 0;
        _cost("08", "Transfer to an address without tokens", transfer(alice, bob, 1 ether));
    }

    function test_gas09_transferToHolder() public {
        _done(transfer(alice, bob, 1 ether));
        gasSpent = 0;
        _cost("09", "Transfer to an address with tokens", transfer(alice, bob, 1 ether));
    }

    function test_gas10_freeze() public {
        gasSpent = 0;
        _cost("10", "Freeze part of a balance (FREEZE)", freeze(alice, FROZEN));
    }

    function test_gas11_seize() public {
        gasSpent = 0;
        _cost("11", "Forced transfer without a freeze (SEIZE)", seize(alice, authority, 1 ether));
    }

    function test_gas12_replaceWallet() public {
        gasSpent = 0;
        _cost("12", "Move an owner to a new wallet", replaceWallet(alice, makeAddr("alice, new wallet")));
    }

    function test_gas13_pause() public {
        gasSpent = 0;
        _cost("13", "Pause the token", pause());
    }

    function _cost(string memory id, string memory name, Outcome outcome) private view {
        require(outcome != Outcome.Refused, "a measured step was refused");
        string memory cost = outcome == Outcome.Done ? vm.toString(gasSpent) : "";
        if (outcome == Outcome.Done) assertGt(gasSpent, 21_000, "gas of a whole transaction was expected");
        console.log(string.concat("GAS|", title(), "|", id, "|", name, "|", cost));
    }
}
