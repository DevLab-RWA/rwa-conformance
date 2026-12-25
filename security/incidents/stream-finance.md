# Stream Finance, November 4, 2025

Yield-bearing stablecoin xUSD, several networks.

**What happened.** Stream said that an external fund manager had reported a loss of about $93 million of its assets
([Stream](https://x.com/StreamDefi/status/1985556360507822093)). It stopped deposits and withdrawals and
[hired a law firm](https://www.theblock.co/post/377400/stream-finance-halts-withdrawals-93-million-loss) to investigate. xUSD fell from about
$1.26 to about $0.26 within a day ([Pharos](https://pharos.watch/learn/case-studies/stream-elixir-contagion-2025/)). The stablecoin deUSD of Elixir had about 65% of its backing
[lent to Stream](https://chaoslabs.xyz/posts/defi-s-contagion-loop-the-cost-of-hidden-dependencies) and was
[closed](https://www.theblock.co/post/377961/elixir-sunsets-deusd-synthetic-stablecoin-following-stream-finance-unwinding-aims-full-redemptions).

**Amount.** The loss of about $93 million is Stream's own figure. Analysts estimated the
[debts linked to Stream](https://www.theblock.co/news/defi/2025-11-04-analysts-map-285m-in-potential-exposure-across-defi-after-stream-finances-93m-loss-377491)
at about $285 million. The two numbers measure different things and should not be added together.

**Root cause.** Not established. A [lawsuit](https://www.dlnews.com/articles/defi/stream-finance-founders-sue-partner-over-alleged-93m-loss/) about
the loss was filed in December 2025. The loss happened outside the contracts. According to Pharos and Webacy, it spread because
lending markets used a price of xUSD that was fixed above the market; accounts differ whether at
[$1](https://pharos.watch/learn/case-studies/stream-elixir-contagion-2025/) or at
[about $1.26](https://www.webacy.com/blog/msusd-anatomy-of-a-stablecoin-that-was-built-to-lose-a-run).

**Checklist.** O10 and O11: limits and independent checks for external managers, disclosure of circular positions. C10 and C13:
no fixed price for collateral.

**rwa-watch.** The loss itself is not visible to any rule. The gap between a fixed price and the market is visible to
`oracle-deviation` only if both prices come from contracts that answer like Chainlink feeds.
