# CrediX, August 4, 2025

Lending market, Sonic.

**What happened.** On July 29 the address later used in the attack
[received five roles](https://sonicscan.org/tx/0x0cc3520951a2b41281dcc9a0d37ef3f7f139b75675d83ae72e3b8e903334f35e) in the market's ACLManager,
among them the bridge role. The grant went through a Safe that needs two of three signatures (on-chain). Six days later the
address used the bridge role to mint deposit tokens with nothing behind them and borrowed real assets against them
([SlowMist](https://x.com/SlowMist_Team/status/1952312873822396712), [PeckShield](https://x.com/peckshield/status/1952317721271488693)).

**Amount.** About $4.5 million, according to [CertiK](https://x.com/CertiKAlert/status/1952325010649174176). The address minted 2.5 million
acUSDC and 3.25 million acscUSD (on-chain, [QuillAudits](https://www.quillaudits.com/blog/hack-analysis/credix-finance-4.5m-exploit)).

**Root cause.** An address that should not have had the bridge role used it. Why the role was granted is not established. The
Block wrote of a compromised admin wallet, QuillAudits suspects an insider. Neither is proven, and no explanation by CrediX
was found.

**Afterwards.** CrediX took its site offline on the day of the attack and promised to reimburse users within 24 to 48
hours. By August 8 the site had not returned and its X account was
[inactive](https://www.theblock.co/post/366159/credix-team-vanishes-after-4-5-million-exploit-deletes-socials-and-takes-website-offline).
No reliable report of a repayment was found.

**Checklist.** C1 and C3: who holds each role, and is an unknown address among them. O9: somebody confirms each grant. C6 and
C14: a bridge mints only against a real message.

**rwa-watch.** The grant is visible to `role-change` if the ACLManager is watched as a target with `type: contract`, possible since
version 1.1.0. A replay over block 40687491 reports all five roles, six days before the attack. Watching only the token
acUSDC is not enough: a replay for it over the same block reported nothing.
