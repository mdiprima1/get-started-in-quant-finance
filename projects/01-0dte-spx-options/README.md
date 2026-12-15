# Project 1: Same-Day S&P 500 Index Options (0DTE)

**Read first:** [0DTE-SPX-Options-Project-Brief.pdf](0DTE-SPX-Options-Project-Brief.pdf). It holds the eight building blocks, the five hypotheses, the method rules and the 12-week plan.

## Building blocks (weeks 1–4)

1. What an option is
2. What determines an option's price
3. Volatility, measured
4. Black-Scholes as a pricing machine
5. The straddle and the expected move
6. The Greeks, first and second order
7. The volatility risk premium
8. A fair test

Each block has a notebook exercise, a strategy exercise (two or three QuantConnect backtests on SPY and its monthly options, compared over 2018–2025) and one check question. Example, Block 1: buy and hold SPY; buy monthly calls instead; sell monthly puts instead; compare the payouts in rising, flat and falling months.

Stage 2 starts when you can explain all eight without notes.

## Required research (weeks 5–11)

| Part | Weeks | Question |
|---|---|---|
| Hypothesis 1 | 5–7 | At 10:00 New York time, does the at-the-money same-day straddle price a larger move than the index makes by the 16:00 close, and does the difference survive trading costs? |
| GEX index and Hypothesis 2 | 8–9 | Build a daily index of market maker gamma (GEX) in QuantConnect. Does the S&P 500 move more on days when dealers are short gamma? |
| Core volatility strategies | 10 | How do put-writing, covered calls, short strangles, iron condors, delta-hedged short straddles, protective puts and same-day short straddles compare on return, risk and stress periods? |

The held-back final year is tested once, in week 11, for all three parts.

## Optional extensions (after week 10)

1. The same-day premium on Federal Reserve decision days.
2. The same-day premium by time of day.
3. Index pinning near the strike with the largest open interest.

## Data

QuantConnect US Index Options: SPXW minute quotes, trades and open interest. QuantConnect US Index Option Universe: daily open interest, implied volatility and Greeks for every SPX and SPXW contract, used for the GEX index. Building blocks: SPY and its monthly options. A same-day expiry exists on every weekday from 19 May 2022; the sample starts on 1 June 2022.

The PDF is built from [source/brief.md](source/brief.md) with `source/build.sh` (pandoc and weasyprint).
