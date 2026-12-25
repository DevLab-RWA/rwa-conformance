#!/usr/bin/env bash
# Fetch the pinned samples and build each one with its own compiler settings
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
deps="$root/.deps"

# fetch <directory> <repository> <commit>
fetch() {
    local dir="$deps/$1"
    if [ -d "$dir/.git" ] && [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null)" = "$3" ] &&
        [ -z "$(git -C "$dir" status --porcelain 2>&1)" ]; then return; fi
    rm -rf "$dir"
    git init -q "$dir"
    git -C "$dir" config core.autocrlf false
    git -C "$dir" fetch -q --depth 1 "https://github.com/$2.git" "$3"
    git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

# build <sample>
build() {
    echo "building $1"
    mkdir -p "$deps/build"
    rm -rf "$deps/build/$1"
    cp -R "$root/samples/$1" "$deps/build/$1"
    forge build --root "$deps/build/$1" --quiet
}

mkdir -p "$deps"
fetch forge-std foundry-rs/forge-std bf647bd6046f2f7da30d0c2bf435e5c76a780c1b
fetch openzeppelin-5.6.1 OpenZeppelin/openzeppelin-contracts 5fd1781b1454fd1ef8e722282f86f9293cacf256
fetch openzeppelin-4.9.6 OpenZeppelin/openzeppelin-contracts dc44c9f1a4c3b10af99492eed84f83ed244203f6
fetch openzeppelin-upgradeable-4.9.6 OpenZeppelin/openzeppelin-contracts-upgradeable 2d081f24cac1a867f6f73d512f2022e1fa987854
fetch openzeppelin-4.2.0 OpenZeppelin/openzeppelin-contracts 9fbc1d71c0ed4c68a0bc160c69df1f85e94d2d8e
fetch openzeppelin-community-base OpenZeppelin/openzeppelin-contracts 4477f154a6ce97f1d366ed7458d24514dd639dd3
fetch openzeppelin-community OpenZeppelin/openzeppelin-community-contracts c8af6e6ef099726e5d4e1e6547dcd4273d603536
fetch rwa-platform-evm DevLab-RWA/rwa-platform-evm 2213e2e2162efff3460aa018d14777cc50b0fe5e
fetch t-rex ERC-3643/ERC-3643 b6c5fabf86e733ede017fef754d59eeb8f80e3f4
fetch onchain-id onchain-id/solidity a483cda6821e3883497972d36d0c4c1e1693e483
fetch universal-token Consensys/UniversalToken 54320c6f7a8ee1fd7fcb19073e9c122e1e8f96f9
fetch erc1820 0xjac/ERC1820 885549fe3e9f0fd22444f78532be3dce4ee8a5e2

for sample in "$root"/samples/*/; do build "$(basename "$sample")"; done
