---
title: "Project 1: Same-Day S&P 500 Index Options"
subtitle: "Project brief: building blocks, hypotheses and 12-week plan"
author: "Prepared by Marco Di Prima for Justin, Yale University"
date: "15 December 2026"
---

# Purpose

This project produces one complete piece of options research. Same-day options on the S&P 500 index, called 0DTE options ("zero days to expiry"), are the most traded options product in the United States. Cboe reports that they made up 59% of all SPX option volume in 2025, an average of 2.3 million contracts a day.

At the end of 12 weeks you have:

1. A public GitHub repository with notebooks, backtest code and a written paper.
2. A measured answer to one precise question, with its period and its trading costs.
3. Working knowledge of option pricing, implied and realised volatility and the Greeks.
4. A project you can explain to a trader or a portfolio manager in 60 seconds, and defend for 20 minutes.

The project frames 0DTE options as a research subject: who pays whom, how much, and why. It does not frame them as a trading system. This framing is what a bank derivatives desk or a hedge fund volatility team wants to hear.

# The instrument

| Item | Detail |
|---|---|
| Underlying | S&P 500 index (SPX), a cash index; you cannot trade it directly |
| Option class | SPXW, the weekly and daily SPX options |
| Exercise | European: exercise only at expiry |
| Settlement | Cash; SPXW settles on the official index close at 16:00 New York time |
| Contract size | 100 × the index level; at SPX 6,000 one contract controls USD 600,000 of index exposure |
| Daily expiries | Every weekday since 19 May 2022, the first Thursday expiry. Tuesday expiries began on 26 April 2022 |

**Sample period.** A same-day expiry exists on every trading day from late May 2022. Use **1 June 2022** as the start of the sample so that every weekday has a contract. Hold back the most recent 12 months of data until week 10 (see "Method rules").

**Platform.** You write and run all Python code in QuantConnect, in the web browser, on the free account. You install nothing on your computer.

**Data.** QuantConnect holds minute bars for SPX and SPXW options from January 2012, with bid and ask quotes, trades and open interest. Its documentation states that the option universe data includes daily implied volatility and Greeks. Use the quote bars (bid and ask), not trade prices, to value options.

# How the program is built

The program has three stages. Each stage builds on the one before it.

| Stage | Weeks | Goal |
|---|---|---|
| 1. Foundations | 1–3 | Learn eight building blocks, one at a time, each with a short QuantConnect exercise |
| 2. Core research | 4–8 | Test Hypothesis 1 on every trading day, then turn it into a backtest |
| 3. Depth | 9–12 | Add one extension, test robustness, run the held-back year, write the paper |

You move from stage 1 to stage 2 when you can explain all eight building blocks to Marco without notes.

**Ignore these until the week shown.** They matter, but they get in the way of the foundations:

| Topic | When it enters |
|---|---|
| The QuantConnect algorithm (backtest) code | Week 7 |
| Commissions, exchange fees and margin | Week 8 |
| Formal significance tests that allow for related days | Week 9 |
| Hypotheses 2 to 5 | Week 9 |
| The mathematical derivation of Black-Scholes | Not needed in this program |

# The eight building blocks (weeks 1–3)

Each block has the idea, a short exercise in a QuantConnect notebook, and one check question. Learn each block from Natenberg and with an AI tool as tutor. Write your answer to the check question in your weekly log.

## Block 1: what an option is

A call gives its owner the right to buy the index at a fixed price, the strike, at expiry. A put gives the right to sell at the strike. SPX options settle in cash: at expiry the owner of a call receives (index − strike) × 100 dollars if that amount is positive, and nothing otherwise.

- **Exercise:** plot the value at expiry of a 6,000 call, a 6,000 put and a 6,000 straddle (one call plus one put) for index levels from 5,800 to 6,200.
- **Check:** SPX closes at 6,030. What does the owner of one 6,000 straddle receive?

## Block 2: what determines an option's price

An option's price has two parts: intrinsic value (what it pays if it expired now) and time value (the rest). Five inputs determine the price: the index level, the strike, the time to expiry, the volatility and the interest rate. Four of the five are known. Volatility is the only input the market must estimate.

- **Check:** why is an at-the-money option worth more with one week to expiry than with one hour?

## Block 3: volatility, measured

Realised volatility is the standard deviation of the index's returns, converted to an annual figure. For daily returns, multiply by √252, because a year has about 252 trading days.

- **Exercise:** load SPX daily closes for 2023 to 2025. Compute and plot the 20-day realised volatility.
- **Check:** a daily standard deviation of 1% equals what annual volatility?

## Block 4: Black-Scholes as a pricing machine

The Black-Scholes formula takes the five inputs from Block 2 and returns an option price. Use it; do not derive it. Run in reverse, it answers a second question: which volatility makes the formula's price equal the market price? That number is the **implied volatility**, the market's price for future movement.

- **Exercise:** ask an AI tool to write a Black-Scholes function in your notebook. Price a call. Then find, by trial, the volatility that reproduces a given price.
- **Check:** the market price of an option rises and nothing else changes. What happened to its implied volatility?

## Block 5: the straddle and the expected move

When the strike equals the current index level, the straddle price approximates the market's expected absolute move until expiry:

<p class="formula">Straddle ≈ 0.8 × S × σ × √T</p>

where S is the index level, σ is the implied volatility (annual) and T is the time to expiry in years.

*Illustration (not market data):* at S = 6,000, σ = 15% and 6 of 6.5 trading hours left, T = (6/6.5)/252. The straddle is about 43.5 index points, a 0.72% expected move.

- **Exercise:** for one day, 3 January 2023, find the at-the-money SPXW straddle expiring that day at 10:00. Compare its price with the index move from 10:00 to the 16:00 close. Check every number by hand in a spreadsheet. This exercise is Hypothesis 1 for a single day.
- **Check:** the straddle costs 40 points and the index moves 25 points by the close. Who gains, the buyer or the seller, and how many dollars per contract, before costs?

## Block 6: the Greeks, as intuition

The Greeks measure how an option's price reacts to change:

- **Delta:** the change in option price for a 1-point move in the index.
- **Gamma:** the change in delta for a 1-point move in the index.
- **Theta:** the value the option loses as time passes.
- **Vega:** the change in option price for a 1-point change in implied volatility.

Near expiry, an at-the-money option's gamma rises sharply and its theta accelerates. A seller of a same-day straddle collects theta all day and loses whenever the index moves further than the straddle priced. This trade-off is the subject of the whole project.

- **Exercise:** with your Black-Scholes function, plot the delta and gamma of an at-the-money call as the time left falls from 6.5 hours to 10 minutes.
- **Check:** why is the seller of a same-day straddle most exposed in the last hour of trading?

## Block 7: the volatility risk premium

On average, implied volatility on equity indices exceeds the volatility that follows. Option buyers pay for protection; option sellers collect the premium and absorb occasional large losses. Carr and Wu (2009) document this for options with weeks or months to expiry. Whether it holds for options that live six hours is the question of this project.

- **Exercise:** plot the VIX index (the 30-day implied volatility of the S&P 500) against the realised volatility of the following 30 days, for 2023 to 2025.
- **Check:** why would an investor pay more for options than they are worth on average?

## Block 8: a fair test

A result counts only if the test was fair. Four rules make it fair: write the hypothesis before you look at the data; hold back the most recent data; include the cost of the bid-ask spread; check one day by hand.

- **Exercise:** write the pre-registration of Hypothesis 1 (see the template) and commit it to your repository.
- **Check:** why does testing ten rule variations and reporting the best one overstate the result?

**Readiness check, end of week 3.** Marco asks the eight check questions in a 30-minute call. When you answer them without notes, stage 2 starts.

# Hypotheses

**Hypothesis 1 is the project.** Hypotheses 2 to 5 are extensions: read them after week 6, and choose one with Marco in week 9.

## Hypothesis 1 (core): same-day options price more movement than occurs

> At 10:00 New York time, the mid price of the at-the-money SPXW straddle expiring that day exceeds, on average, the absolute move of the S&P 500 from 10:00 to the 16:00 close.

| Item | Specification |
|---|---|
| Measurement, per day | Implied move I = straddle mid at 10:00 ÷ SPX at 10:00. Realised move R = abs(SPX close − SPX at 10:00) ÷ SPX at 10:00. |
| Result to report (week 6) | Average I, average R, average I − R, and the share of days with I > R |
| Decision rule | Support if I exceeds R on average and on more than half of the days. In week 9 you add a formal significance test |
| Trading version (weeks 7–8) | Sell the straddle at the bid at 10:00 and hold to settlement. Report daily profit and loss, the worst day and the worst month |
| What it teaches | Implied versus realised volatility, the straddle, the volatility risk premium, bid-ask costs, the risk of rare large losses |

Why 10:00 and not 09:30: the first 30 minutes after the open have wide bid-ask spreads and unstable quotes. Test 09:45 and 10:30 as variations in week 9.

## Hypothesis 2: the premium differs on Fed decision days

> On days with a scheduled Federal Reserve rate decision (announced at 14:00), the same-day straddle prices a larger move than on other days, and the gap I − R differs from the gap on other days.

Measurement: split the Hypothesis 1 dataset by event day. About 8 Fed decision days fall in each year, so the sample is small; report it honestly. This hypothesis teaches event volatility and the problem of small samples. Inflation (CPI) and jobs reports are released at 08:30, before the open; test them as a second split.

## Hypothesis 3: out-of-the-money options carry more premium than at-the-money options

> Short 10-delta strangles (a put and a call, each with a delta of 0.10, which is roughly a 10% chance of expiring in the money) earn more premium per unit of realised loss than the short at-the-money straddle.

This hypothesis teaches the volatility smile and skew: out-of-the-money puts are priced at higher implied volatility because investors pay for crash protection. Add a defined-risk version, the iron condor, which buys 5-delta wings to cap the loss. Compare the three structures on return, worst day and return per unit of margin.

## Hypothesis 4: the premium depends on the time of day

> The gap between implied and realised move, per hour of remaining life, is larger for straddles sold at 10:00 than for straddles sold at 13:00 or 15:00.

This hypothesis teaches theta decay and gamma: late in the day the option is cheap in points but its gamma is very high. It also shows how intraday volatility is distributed: the open and the close move more than midday.

## Hypothesis 5 (advanced): pinning near large open interest

> On expiry days, the S&P 500 closes closer to the SPXW strike with the largest open interest than a random strike near the index would predict.

This hypothesis teaches market microstructure and dealer hedging: dealers who are long gamma hedge in a way that can pull the index toward heavily traded strikes. QuantConnect holds open interest once a day, so the measurement uses the previous day's open interest. Attempt it only after Hypothesis 1 is complete.

# Method rules

Rules 1, 2, 6 and 7 apply from week 3. Rules 3, 4 and 5 apply from week 7, when you build the backtest.

1. **Pre-register.** Before you compute any result, commit to your repository the hypothesis, data, period, measurement and decision rule. The commit date records the order.
2. **Hold back data.** The sample runs from 1 June 2022. Keep the most recent 12 months untouched. You examine the held-back period once, in week 10, with the final rules.
3. **Count your variations.** Record every rule variation you test (entry time, strikes, stop-loss). Report the number in the paper. Ten variations tested and the best one reported is a weaker result than one rule tested once.
4. **Use quotes, not trades.** Sell at the bid and buy at the ask. Value positions at the mid. Add commissions and exchange fees per contract (from week 8; use QuantConnect's Interactive Brokers fee model as a starting point).
5. **Check timestamps.** QuantConnect bars are stamped at the end of the bar. Confirm, for one day by hand, that the 10:00 prices you use were available at 10:00 and not later.
6. **Check one day by hand.** For one day, compute every number in a spreadsheet from the raw bars and compare it with your code.
7. **Report every number with its period.** "From 1 June 2022 to 31 December 2025 (n = 900 trading days)" — the count here is an example; use your own.

# 12-week plan

| Week | Dates (2027) | Work | Committed result |
|---|---|---|---|
| 1 | 4–10 Jan | Setup; QuantConnect Boot Camp; Blocks 1–2; Natenberg ch. 1–3 | Public repository; `00_payoffs.ipynb` |
| 2 | 11–17 Jan | Blocks 3–4; Natenberg ch. 4–6 | `01_volatility.ipynb`; `02_black_scholes.ipynb`; CV entry |
| 3 | 18–24 Jan | Blocks 5–8; readiness check with Marco | `03_first_day.ipynb`, checked by hand; pre-registration of Hypothesis 1 |
| 4 | 25–31 Jan | Build the daily dataset for one month; fix data problems | One month of data, with a data-problems note |
| 5 | 1–7 Feb | Extend the dataset to the full in-sample period | `04_dataset.ipynb`; one row per day |
| 6 | 8–14 Feb | Test Hypothesis 1 | `05_hypothesis_test.ipynb`; first result in the weekly log |
| 7 | 15–21 Feb | Write the QuantConnect algorithm that sells the 10:00 straddle at the bid | First backtest |
| 8 | 22–28 Feb | Add commissions, fees and margin; check the backtest against the notebook | Backtest matches the notebook within costs |
| 9 | 1–7 Mar | One extension hypothesis; formal significance test; robustness by year and entry time | Extension result; robustness table with the count of variations |
| 10 | 8–14 Mar | Run the final rules once on the held-back 12 months | Held-back result, reported whatever it shows |
| 11 | 15–21 Mar | Write the paper; mock interview with Marco | Paper draft |
| 12 | 22–28 Mar | Final paper, repository README, CV result line | Paper PDF; final README |

# What a strong result looks like

A strong project is not one that finds a profitable strategy. It is one where:

1. The question is precise and was written down before the data was examined.
2. The data is clean, and its problems are documented.
3. Every number has a period, a sample size and a cost assumption.
4. The held-back year was tested once and reported whatever it showed.
5. You can explain every line of code and every number without notes.

A finding that the premium disappears after costs is as valuable on a CV as a finding that it survives.

# Questions to answer in your paper

1. How large is the same-day volatility premium on SPX, in index points and in percent?
2. Who is on the other side of the trade, and why do they accept paying it?
3. What share of the premium does the bid-ask spread consume?
4. What happened on the worst five days, and could a rule have avoided them without hindsight?
5. Did the premium change between 2022 and the held-back year, as 0DTE volume grew?

# References

- Bakshi, G. and Kapadia, N. (2003). "Delta-Hedged Gains and the Negative Market Volatility Risk Premium." *Review of Financial Studies* 16(2).
- Bandi, F., Fusari, N. and Renò, R. (2023). "0DTE Option Pricing." Working paper, SSRN.
- Carr, P. and Wu, L. (2009). "Variance Risk Premiums." *Review of Financial Studies* 22(3).
- Cboe Global Markets (2026). "Cboe Global Markets Reports Trading Volume for December and Full Year 2025." Press release.
- Cboe Global Markets (2022). "Cboe to Add Tuesday and Thursday Expirations for SPX Weeklys Options." Press release, 13 April 2022.
- Dim, C., Eraker, B. and Vilkov, G. (2024). "0DTEs: Trading, Gamma Risk and Volatility Propagation." Working paper, SSRN.
- Natenberg, S. (2015). *Option Volatility and Pricing*, 2nd edition. McGraw-Hill.
- QuantConnect. US Index Options dataset and index options documentation, quantconnect.com/docs/v2.

*This brief is for education. It contains no investment advice. Every result produced under it is a backtest on historical data and does not show future returns.*
