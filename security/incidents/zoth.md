# Zoth, March 21, 2025

RWA restaking protocol, Ethereum.

**What happened.** The deployer's account [replaced the code](https://etherscan.io/tx/0xb2335f7bf58abbcaa006d0a2bed7db2c64a5dabed56fb1759260adc012c49abe)
behind the proxy of a vault. Thirty-six seconds later 8,851,750 USD0++ were
[withdrawn](https://etherscan.io/tx/0x33bf669d125d11c432ac9b52b9d56161101c072fd8b0ac2aa390f5760fb50ca4) and exchanged for DAI and then
ETH ([Blockscope](https://research.blockscope.co/zoth-vault-breach)).

**Amount.** About $8.4 million at the price of that day
([Halborn](https://www.halborn.com/blog/post/explained-the-zoth-hack-march-2025); [QuillAudits](https://www.quillaudits.com/blog/hack-analysis/zoth-loose-8.4m-dollar-due-to-access-control)
gives $8.48 million).

**Root cause.** According to Halborn, the attacker got the key of the deployer's account. That account alone could
upgrade the vault. How the key was obtained is not public.

**Afterwards.** In May 2025 Zoth [announced](https://www.prnewswire.com/news-releases/zoths-next-chapter-advancing-secure-scalable-rwa-infrastructure-302450470.html)
a compensation programme.

**Checklist.** C2: no single account can upgrade. C4 and O5: upgrades wait in a queue that somebody watches. O2: where the
deployer's key lives.

**rwa-watch.** The change is visible to `upgrade` if the vault is watched as a target with `type: contract`, possible since version
1.1.0. A replay over block 22094140 reports the new code. The withdrawal came thirty-six seconds later, so a report alone
would hardly have stopped it.
