# Project 1: Same-Day S&P 500 Index Options (0DTE)

**Read first:** [0DTE-SPX-Options-Project-Brief.pdf](0DTE-SPX-Options-Project-Brief.pdf). It holds the concepts, the five hypotheses, the method rules and the 12-week plan.

## The question

Are same-day S&P 500 options priced above the index moves they insure, and does the difference survive trading costs?

## Hypotheses

| # | Hypothesis | Teaches | When |
|---|---|---|---|
| 1 | At 10:00 New York time, the at-the-money same-day straddle prices a larger move than the index makes by the 16:00 close. | Implied versus realised volatility, the volatility risk premium, trading costs | Core: weeks 2–7 |
| 2 | The premium differs on Federal Reserve decision days. | Event volatility, small samples | Extension |
| 3 | Out-of-the-money options carry more premium than at-the-money options; iron condors cap the loss. | Volatility smile and skew, defined risk | Extension |
| 4 | The premium per hour is larger for straddles sold in the morning than in the afternoon. | Theta decay, gamma, intraday volatility | Extension |
| 5 | The index closes near the strike with the largest open interest on expiry days. | Dealer hedging, market microstructure | Advanced |

Start with Hypothesis 1. Choose one or two extensions with Marco in week 6.

## Data

QuantConnect US Index Options: SPXW minute quotes, trades and open interest, with daily implied volatility and Greeks. A same-day expiry exists on every weekday from 19 May 2022; the sample starts on 1 June 2022.

The PDF is built from [source/brief.md](source/brief.md) with `source/build.sh` (pandoc and weasyprint).
