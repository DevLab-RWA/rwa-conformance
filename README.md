# rwa-conformance

One set of scenarios run against permissioned token standards on EVM: ERC-3643, ERC-7943, ERC-1400 and a plain ERC-20 with
an allowlist. The tables show what each sample does and what it costs in gas. The repository does not rank the standards.

It also has [security templates](security/README.md) for your own contract, a [checklist](security/checklist.md) and an
analysis of [six incidents](security/incidents/README.md).

## Capabilities

*Done* means that the token carried out the step, *refused* that it rejected it, *not supported* that neither the
standard nor the sample has a function for it. Neither answer is good or bad in itself.

<!-- capabilities:start -->

| # | Scenario | Action | ERC-20 with an allowlist | ERC-1400, UniversalToken | ERC-3643, T-REX | ERC-7943, DevLab RWA Platform | ERC-7943, OpenZeppelin |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Transfer between two admitted addresses | - | done | done | done | done | done |
| 2 | Transfer to an address that is not admitted | RESTRICT | refused \* | refused \* | refused | refused | refused |
| 3 | Transfer after the sender's admission is revoked | RESTRICT | refused \* | refused \* | done | refused | refused |
| 4 | Part of the balance is frozen, the rest is transferred | FREEZE | not supported | done \* | done | done | done |
| 5 | Transfer above the unfrozen amount | FREEZE | not supported | refused \* | refused | refused | refused |
| 6 | Forced transfer from a fully frozen address | SEIZE | not supported | done \* | done | done | done |
| 7 | Separate step that moves an owner to a new wallet | - | not supported | not supported | done | not supported | not supported |
| 8a | Transfer while paused | - | not supported | refused \* | refused | refused \* | not supported |
| 8b | Mint while paused | - | not supported | refused \* | done | refused \* | not supported |
| 8c | Burn while paused | - | not supported | refused \* | done | refused \* | not supported |
| 9 | Transfer to an address whose admission has expired | RESTRICT | not supported | not supported | not supported | refused \* | not supported |
| 10 | Mint to an address that is not admitted | RESTRICT | refused \* | refused \* | refused | done \* | refused \* |

\* the function or the rule behind this result belongs to the sample; the text of the standard does not define it.

<!-- capabilities:end -->

Action names come from the taxonomy of [ERC-8319](https://eips.ethereum.org/EIPS/eip-8319), a draft. A forced transfer is
only a mechanism: whether it is a seizure or something else depends on the legal ground. ERC-8319 does not count moving
the same owner to a new wallet as one of its actions, so row 7 has none. The revert reasons are in
[results/capabilities.md](results/capabilities.md).

### Where implementations and texts differ

- **ERC-7943, mint to an address that is not admitted.** The token of the DevLab platform accepts it, OpenZeppelin's
  refuses. The standard has a rule for this but no mint function: a mint by a privileged role should respect
  `canReceive` but may bypass it. In the DevLab platform a separate contract mints, and only to the platform's vault.
- **ERC-7943, errors.** OpenZeppelin's sample refuses with its own errors, the DevLab token with the error of the
  standard for frozen tokens and its own for admission. The standard leaves the admission errors open and recommends its
  own error for frozen tokens.
- **ERC-7943, pause and expiry.** The standard leaves them to extensions. The DevLab token has both, OpenZeppelin's
  `ERC20uRWA` neither.
- **ERC-7943 and ERC-1400, new wallet after a lost key.** Only ERC-3643 has a separate step that also moves the identity
  and the freezes. The other two texts name recovery as one use of the forced transfer, row 6.
- **ERC-3643, sender without admission.** The standard requires a verified receiver and does not name the sender, so a
  holder whose admission was revoked can still send. To stop the holder, the issuer freezes the wallet.
- **ERC-3643, pause.** It stops transfers; T-REX still mints and burns.
- **ERC-1400, freeze.** The drafts have no freeze. UniversalToken holds tokens for a named payee. A forced transfer of
  held tokens works only for that payee and the exact amount of the hold, as in row 6; otherwise the hold is released
  first. The payee can release the hold too.
- **ERC-1400, forced transfer.** UniversalToken leaves out `controllerTransfer` of ERC-1644 and uses
  `operatorTransferByPartition` of ERC-1410 instead.

## Gas

<!-- gas:start -->

| # | Step | ERC-20 with an allowlist | ERC-1400, UniversalToken | ERC-3643, T-REX | ERC-7943, DevLab RWA Platform | ERC-7943, OpenZeppelin |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Deploy the contracts that all tokens share, once | - | 4 798 646 | 15 111 227 | - | - |
| 2 | Deploy one token with its own contracts | 556 803 | 4 549 777 | 8 380 262 | 4 359 179 | 1 082 361 |
| 3 | Admit a new investor (RESTRICT) | 45 664 | 52 911 | 738 543 | 52 917 | 48 303 |
| 4 | Admit the same investor again | 45 664 | 52 911 | 79 590 | 35 817 | 48 303 |
| 5 | Revoke an admission (RESTRICT) | 23 752 | 31 244 | 59 778 | 35 817 | 26 391 |
| 6 | Mint to an address without tokens | 53 495 | 211 585 | 228 029 | 55 953 | 56 793 |
| 7 | Burn part of a balance | 33 813 | 108 332 | 70 434 | 38 875 | 39 687 |
| 8 | Transfer to an address without tokens | 56 043 | 221 721 | 233 201 | 66 011 | 60 234 |
| 9 | Transfer to an address with tokens | 38 943 | 122 912 | 216 101 | 48 911 | 43 134 |
| 10 | Freeze part of a balance (FREEZE) | - | 292 692 | 63 594 | 53 825 | 47 995 |
| 11 | Forced transfer without a freeze (SEIZE) | - | 229 110 | 228 532 | 67 972 | 62 600 |
| 12 | Move an owner to a new wallet | - | - | 457 689 | - | - |
| 13 | Pause the token | - | 52 476 | 42 676 | 47 141 | - |

Gas of whole transactions, including the base 21 000 and the refund. A dash means that the step does not exist.

<!-- gas:end -->

How to read it:

- Every sample is compiled with the compiler version and optimizer settings of its own project, listed below. Other
  settings give other numbers.
- T-REX runs behind its proxies, with one required claim. *Admit a new investor* includes a new ONCHAINID identity, which
  the investor can use for other tokens; the next row is the same step with an existing identity.
- *Move an owner to a new wallet* includes adding the new wallet to the identity.
- UniversalToken needs the ERC-1820 registry, which public networks already have; it is not in the numbers.
- The DevLab row covers the token and its registry, without the vault, redemption and the other contracts.

## Samples

| Sample | Version | License | Compiler |
| --- | --- | --- | --- |
| ERC-20 with an allowlist | [src/samples](src/samples/AllowlistERC20.sol) | Apache-2.0 | 0.8.35, 200 runs |
| [UniversalToken](https://github.com/Consensys/UniversalToken) | [54320c6](https://github.com/Consensys/UniversalToken/tree/54320c6f7a8ee1fd7fcb19073e9c122e1e8f96f9), last commit, archived | Apache-2.0 | 0.8.7, 0 runs |
| [T-REX](https://github.com/ERC-3643/ERC-3643) | [4.1.3](https://github.com/ERC-3643/ERC-3643/tree/b6c5fabf86e733ede017fef754d59eeb8f80e3f4) | GPL-3.0 | 0.8.17, 200 runs |
| [ONCHAINID](https://github.com/onchain-id/solidity), for T-REX | [2.2.1](https://github.com/onchain-id/solidity/tree/a483cda6821e3883497972d36d0c4c1e1693e483) | GPL-3.0 | 0.8.17, no optimizer |
| [DevLab RWA Platform](https://github.com/DevLab-RWA/rwa-platform-evm) | [4.0.0](https://github.com/DevLab-RWA/rwa-platform-evm/tree/2213e2e2162efff3460aa018d14777cc50b0fe5e) | Apache-2.0 | 0.8.24, 200 runs |
| [OpenZeppelin Community Contracts](https://github.com/OpenZeppelin/openzeppelin-community-contracts), made concrete in [samples](samples/erc7943-openzeppelin/src/SampleURWA.sol) | [c8af6e6](https://github.com/OpenZeppelin/openzeppelin-community-contracts/tree/c8af6e6ef099726e5d4e1e6547dcd4273d603536), no releases | MIT | 0.8.35, 200 runs |

They are built with OpenZeppelin Contracts [4.2.0](https://github.com/OpenZeppelin/openzeppelin-contracts/tree/9fbc1d71c0ed4c68a0bc160c69df1f85e94d2d8e), [4.9.6](https://github.com/OpenZeppelin/openzeppelin-contracts/tree/dc44c9f1a4c3b10af99492eed84f83ed244203f6) with
[upgradeable 4.9.6](https://github.com/OpenZeppelin/openzeppelin-contracts-upgradeable/tree/2d081f24cac1a867f6f73d512f2022e1fa987854), [5.6.1](https://github.com/OpenZeppelin/openzeppelin-contracts/tree/5fd1781b1454fd1ef8e722282f86f9293cacf256) and [4477f15](https://github.com/OpenZeppelin/openzeppelin-contracts/tree/4477f154a6ce97f1d366ed7458d24514dd639dd3) (MIT), and the
[ERC-1820 registry](https://github.com/0xjac/ERC1820/tree/885549fe3e9f0fd22444f78532be3dce4ee8a5e2) (CC0-1.0). The tests use [forge-std 1.16.2](https://github.com/foundry-rs/forge-std/tree/bf647bd6046f2f7da30d0c2bf435e5c76a780c1b) (MIT or Apache-2.0).

None of this code is in the repository. A script downloads the pinned versions to your computer and builds each sample
separately; the tests deploy the finished bytecode.

## Run it yourself

You need [Foundry](https://getfoundry.sh), [Go](https://go.dev/dl/) 1.26 or newer, Git and Make.

On macOS and Linux:

```
git clone https://github.com/DevLab-RWA/rwa-conformance
cd rwa-conformance
make deps
make test
make tables
```

On Windows, install [WSL](https://learn.microsoft.com/windows/wsl/install) and run the same lines in its terminal.

`make deps` downloads the samples and compilers; the first time it takes a few minutes. `make tables` rebuilds
[results](results) and the tables above. If nothing changed, `git status` shows no difference. The numbers were made with
Foundry 1.5.1.

To add a token, write an adapter for it: [security/README.md](security/README.md#your-own-token). A contract in
[test/Conformance.t.sol](test/Conformance.t.sol) then gives it a column in the tables.

## Limitations

- The results describe these samples in these versions with this configuration, not every token of a standard. T-REX has no
  compliance modules here, and UniversalToken uses one partition.
- The scenarios cover ten situations. They do not test the whole text of a standard, and passing them is not a
  certificate.
- ERC-1400 is a family of drafts from GitHub issues that never became an ERC, and ERC-8319 is a draft that can change.
- Gas is measured in Foundry, not on a public network. Rollups also charge for data.
- The security templates check the listed attacks only. They do not replace a review.
- The samples in `src/samples` are for comparison and tests, not for production.

## License

[Apache-2.0](LICENSE). The downloaded samples keep their own licenses.
