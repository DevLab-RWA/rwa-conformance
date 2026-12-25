<!-- Built by tools/report from the output of forge test. Do not edit. -->

# Gas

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
