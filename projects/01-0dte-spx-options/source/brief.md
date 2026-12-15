---
title: "Project 1: Same-Day S&P 500 Index Options"
subtitle: "Project brief: building blocks, same-day premium, dealer gamma, volatility strategies and 12-week plan"
author: "Prepared by Marco Di Prima for Justin, Yale University"
date: "15 December 2026"
---

# Purpose

This project produces one complete piece of options research. Same-day options on the S&P 500 index, called 0DTE options ("zero days to expiry"), are the most traded options product in the United States. Cboe reports that they made up 59% of all SPX option volume in 2025, an average of 2.3 million contracts a day.

At the end of 12 weeks you have:

1. A public GitHub repository with notebooks, backtest code and a written paper.
2. Working knowledge of option pricing, implied and realised volatility and all the Greeks, first and second order.
3. An understanding of market maker gamma: how dealers hedge, and how their hedging can dampen or amplify index moves.
4. A daily GEX index (dealer gamma exposure) for the S&P 500, built in QuantConnect.
5. Measured results on the same-day volatility premium and on seven core volatility strategies, with periods and trading costs.
6. A project you can explain to a trader or a portfolio manager in 60 seconds, and defend for 20 minutes.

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

**Sample period.** A same-day expiry exists on every trading day from late May 2022. Use **1 June 2022** as the start of the sample so that every weekday has a contract. Hold back the most recent 12 months of data until week 11 (see "Method rules").

**Platform.** You write and run all Python code in QuantConnect, in the web browser, on the free account. You install nothing on your computer.

**Data.** The building blocks use SPY and its monthly options; QuantConnect holds US equity option data from 2012. The project itself uses SPX same-day options: QuantConnect holds minute bars for SPX and SPXW options from January 2012, with bid and ask quotes, trades and open interest. Its documentation states that the option universe data includes daily implied volatility and Greeks. Use the quote bars (bid and ask), not trade prices, to value options.

# How the program is built

The program has four stages. Each stage builds on the one before it.

| Stage | Weeks | Goal |
|---|---|---|
| 1. Foundations | 1–4 | Learn eight building blocks, two per week. Each block has a notebook exercise and a strategy backtest in QuantConnect |
| 2. The same-day premium | 5–7 | Test Hypothesis 1 on every trading day, then turn it into a same-day options backtest |
| 3. Dealer gamma and volatility strategies | 8–10 | Build the GEX index, test Hypothesis 2, and evaluate seven core volatility strategies |
| 4. Final test and paper | 11–12 | Run the held-back year once, write the paper, practise the interview |

You move from stage 1 to stage 2 when you can explain all eight building blocks to Marco without notes.

**Ignore these until the week shown.** They matter, but they get in the way of the foundations:

| Topic | When it enters |
|---|---|
| Minute-level same-day option data for every trading day | Week 5 |
| Margin requirements | Week 7 |
| Market maker gamma and GEX | Week 8 |
| Formal significance tests that allow for related days | Week 11 |
| Optional extension hypotheses | After week 10, if time allows |
| The mathematical derivation of Black-Scholes | Not needed in this program |

# The eight building blocks (weeks 1–4)

Each block has four parts:

1. **The idea**, in one paragraph. Learn it from Natenberg and with an AI tool as tutor.
2. **A notebook exercise** in a QuantConnect research notebook, to see the idea in data.
3. **A strategy exercise**: two or three QuantConnect backtests that put the idea to work and compare the results.
4. **A check question.** Write your answer in your weekly log.

## Rules for every strategy exercise

| Item | Rule |
|---|---|
| Period | 1 January 2018 to 31 December 2025. The period includes the 2018 volatility spike, the 2020 crash and the 2022 bear market |
| Starting capital | USD 100,000 |
| Instruments | SPY (the S&P 500 exchange-traded fund) and its monthly options, which expire on the third Friday of each month, about 30 days apart |
| Position size | One option contract covers 100 shares. Trade the number of contracts whose share count matches the portfolio value: contracts = portfolio value ÷ (100 × SPY price), rounded down |
| Expiry | SPY options settle into shares. Close or roll each option position on the trading day before expiry |
| Data resolution | Daily or hourly. Minute data makes backtests slow on the free account |
| Results note | For each block, commit a one-page note with a table of: annual return, annual volatility, maximum drawdown (the largest fall from a peak), worst month and share of months with a gain, plus one chart of all equity curves |

Commit each block to its own folder: `foundations/block-1/` holds the notebook, the strategy code and the results note.

## Block 1: what an option is

A call gives its owner the right to buy at a fixed price, the strike, until expiry. A put gives the right to sell at the strike. The buyer pays a premium and can lose only that premium. The seller receives the premium and takes the other side of the payout.

- **Notebook:** plot the value at expiry of a call, a put and a straddle (one call plus one put), all with a strike of 600, for SPY prices from 560 to 640. Then plot the daily price of one real SPY monthly call from listing to expiry.
- **Strategy:** run three backtests and compare them.
    a. Buy SPY and hold it.
    b. Each month, buy at-the-money SPY calls expiring next month. Keep the rest of the portfolio in cash.
    c. Each month, sell at-the-money SPY puts expiring next month, with cash set aside to cover them.
- **Compare:** the payout in rising, flat and falling months. Why does strategy (c) look like strategy (a) in falling months but not in rising ones?
- **Check:** SPY closes at 618 at expiry. What does the owner of one 600 call receive, and what does the seller of one 600 put pay?

## Block 2: what determines an option's price

An option's price has two parts: intrinsic value (what it pays if it expired now) and time value (the rest). Five inputs determine the price: the underlying price, the strike, the time to expiry, the volatility and the interest rate. Four of the five are known. Volatility is the only input the market must estimate.

- **Notebook:** on one date, plot the call prices of the SPY option chain against strike for one expiry. Then plot the price of one strike across expiries from one week to six months. Split each price into intrinsic value and time value.
- **Strategy:** a covered call is SPY plus one sold call per 100 shares. Run three versions, rolled monthly, and compare them with buy-and-hold SPY.
    a. Sell the at-the-money call.
    b. Sell the call with a strike 2% above the SPY price.
    c. Sell the call with a strike 5% above the SPY price.
- **Compare:** the premium collected against the gains given up in strong months, for each strike.
- **Check:** why is an at-the-money option worth more with three months to expiry than with one week?

## Block 3: volatility, measured

Realised volatility is the standard deviation of returns, converted to an annual figure. For daily returns, multiply by √252, because a year has about 252 trading days. High-volatility periods tend to follow each other.

- **Notebook:** compute and plot the 20-day realised volatility of SPY for 2018 to 2025. Mark the five highest-volatility weeks and name the market event behind each.
- **Strategy:** compare two backtests.
    a. Buy SPY and hold it.
    b. Hold SPY with a weight of 15% ÷ 20-day realised volatility, capped at 100%, rebalanced weekly. The rest of the portfolio stays in cash.
- **Compare:** volatility, drawdown and return of the two strategies, in 2020 and 2022 in particular.
- **Check:** a daily standard deviation of 1% equals what annual volatility?

## Block 4: Black-Scholes as a pricing machine

The Black-Scholes formula takes the five inputs from Block 2 and returns an option price. Use it; do not derive it. Run in reverse, it answers a second question: which volatility makes the formula's price equal the market price? That number is the **implied volatility**, the market's price for future movement.

- **Notebook:** ask an AI tool to write a Black-Scholes function. Use it to compute the implied volatility of the at-the-money SPY monthly call on ten dates. Compare your numbers with the implied volatility QuantConnect reports. Then plot SPY's 30-day implied volatility against its 20-day realised volatility for 2018 to 2025.
- **Strategy:** compare two versions of the short put from Block 1.
    a. Sell the at-the-money put every month.
    b. Sell it only in months when its implied volatility is above 20%; hold cash in other months.
- **Compare:** premium collected, number of months traded, worst month.
- **Check:** the market price of an option rises and nothing else changes. What happened to its implied volatility?

## Block 5: the straddle and the expected move

When the strike equals the current price, the straddle price approximates the market's expected absolute move until expiry:

<p class="formula">Straddle ≈ 0.8 × S × σ × √T</p>

where S is the underlying price, σ is the implied volatility (annual) and T is the time to expiry in years.

*Illustration (not market data):* at S = 6,000, σ = 15% and 6 of 6.5 trading hours left, T = (6/6.5)/252. The straddle is about 43.5 index points, a 0.72% expected move.

- **Notebook:** for one day, 3 January 2023, find the at-the-money SPXW straddle expiring that day at 10:00. Compare its price with the S&P 500 move from 10:00 to the 16:00 close. Check every number by hand in a separate notebook cell. This exercise is Hypothesis 1 for a single day.
- **Strategy:** compare two backtests on SPY monthly options.
    a. Each month, buy the at-the-money straddle and hold it until the day before expiry.
    b. Each month, sell the same straddle.
  Record each month's implied move (straddle price ÷ SPY price) and actual move.
- **Compare:** in how many months did the actual move exceed the implied move? This is the monthly version of Hypothesis 1.
- **Check:** the straddle costs 40 points and the index moves 25 points by the close. Who gains, the buyer or the seller, and how many dollars per contract, before costs?

## Block 6: the Greeks

The Greeks measure how an option's price reacts to change. Learn all of them: a markets interview can ask about any one.

**First-order Greeks:**

- **Delta:** the change in option price for a 1-point move in the underlying.
- **Gamma:** the change in delta for a 1-point move in the underlying.
- **Theta:** the value the option loses per day as time passes.
- **Vega:** the change in option price for a 1-point change in implied volatility.
- **Rho:** the change in option price for a 1-point change in the interest rate.

**Second-order Greeks that drive dealer hedging:**

- **Vanna:** the change in delta when implied volatility changes.
- **Charm:** the change in delta as time passes, with nothing else changing.
- **Vomma:** the change in vega when implied volatility changes.

Near expiry, an at-the-money option's gamma rises sharply and its theta accelerates. A seller of a same-day straddle collects theta all day and loses whenever the index moves further than the straddle priced. This trade-off is the subject of the whole project. Gamma returns in week 8, where you measure it for the market makers who hold the other side of most customer trades.

- **Notebook:** with your Black-Scholes function, compute all eight Greeks for an at-the-money SPY call on one date, and compare the first-order values with those QuantConnect reports. Plot the delta and gamma of an at-the-money call as the time left falls from 30 days to 1 day, and on the last day from 6.5 hours to 10 minutes. Plot gamma across strikes for a 30-day and a 1-day option.
- **Strategy:** compare two backtests.
    a. Each month, buy at-the-money SPY calls and hold them.
    b. Buy the same calls and sell SPY shares each day to offset their delta (delta hedging), so that the position no longer gains or loses from small SPY moves.
- **Compare:** how much of the return in (a) came from SPY's direction, and what remains in (b)?
- **Check:** why is the seller of a same-day straddle most exposed in the last hour of trading? Implied volatility falls and the index does not move: what happens to the delta of an out-of-the-money put, and which Greek measures the change?

## Block 7: the volatility risk premium

On average, implied volatility on equity indices exceeds the volatility that follows. Option buyers pay for protection; option sellers collect the premium and absorb occasional large losses. Carr and Wu (2009) document this for options with weeks or months to expiry. Whether it holds for options that live six hours is the question of this project.

- **Notebook:** plot the VIX index (the 30-day implied volatility of the S&P 500) against the realised volatility of the following 30 days, for 2018 to 2025. Compute the share of months in which the VIX was higher.
- **Strategy:** compare two backtests.
    a. The short monthly straddle from Block 5.
    b. The same short straddle, delta-hedged daily with SPY shares as in Block 6.
  The hedged version earns roughly the difference between implied and realised volatility, without a bet on direction.
- **Compare:** the return, the worst month and the months that produced the largest losses.
- **Check:** why would an investor pay more for options than they are worth on average?

## Block 8: a fair test

A result counts only if the test was fair. Four rules make it fair: write the hypothesis before you look at the data; hold back the most recent data; include the cost of the bid-ask spread and commissions; check one day by hand.

- **Notebook:** take the short put from Block 1 and define 20 variants: strikes from at the money to 10% below, and entry on different days of the month. Rank them on 2018 to 2022. Then run all 20 on 2023 to 2025. Does the best variant of the first period stay near the top in the second?
- **Strategy:** run the Block 1 short put two ways, both filled at the bid when selling and at the ask when buying.
    a. No commissions.
    b. QuantConnect's Interactive Brokers fee model.
  Then, in a notebook, measure what the bid-ask spread cost: half the spread times the contracts traded, summed over all trades.
- **Compare:** the share of the return that commissions and the bid-ask spread consume.
- **Also:** write the pre-registration of Hypothesis 1 (see the template) and commit it to your repository.
- **Check:** why does testing ten rule variations and reporting the best one overstate the result?

**Readiness check, end of week 4.** Marco asks the eight check questions in a 30-minute call and reviews the eight results notes. When you answer the questions without notes, stage 2 starts.

# Research: what you test and build (weeks 5–11)

The research has three required parts. Each one produces a result for your paper and a line for your CV.

| Part | Weeks | Result |
|---|---|---|
| Hypothesis 1: the same-day volatility premium | 5–7 | Measured premium and a same-day backtest with costs |
| Market maker gamma, the GEX index and Hypothesis 2 | 8–9 | A daily GEX index built in QuantConnect, and a test of whether dealer gamma changes how much the index moves |
| Core volatility strategies | 10 | A like-for-like evaluation of seven volatility strategies |

## Hypothesis 1 (required): same-day options price more movement than occurs

> At 10:00 New York time, the mid price of the at-the-money SPXW straddle expiring that day exceeds, on average, the absolute move of the S&P 500 from 10:00 to the 16:00 close.

| Item | Specification |
|---|---|
| Measurement, per day | Implied move I = straddle mid at 10:00 ÷ SPX at 10:00. Realised move R = abs(SPX close − SPX at 10:00) ÷ SPX at 10:00 |
| Result to report (week 6) | Average I, average R, average I − R, and the share of days with I > R |
| Decision rule | Support if I exceeds R on average and on more than half of the days. In week 11 you add a formal significance test |
| Trading version (week 7) | Sell the straddle at the bid at 10:00 and hold to settlement, with commissions, fees and margin. Report daily profit and loss, the worst day and the worst month |
| What it teaches | Implied versus realised volatility, the straddle, the volatility risk premium, trading costs, the risk of rare large losses |

Why 10:00 and not 09:30: the first 30 minutes after the open have wide bid-ask spreads and unstable quotes. Test 09:45 and 10:30 as variations in week 11.

## Market maker gamma and the GEX index (weeks 8–9)

**The idea.** Market makers, the dealers at banks and trading firms, take the other side of most customer option trades. They do not want to bet on direction, so they offset their delta by trading the index, in practice through S&P 500 futures. Their gamma decides how that hedging behaves:

- A dealer who is **long gamma** sells as the index rises and buys as it falls. The hedging dampens index moves.
- A dealer who is **short gamma** buys as the index rises and sells as it falls. The hedging amplifies index moves.

GEX (gamma exposure) estimates the total gamma that dealers hold across all SPX options, in dollars.

**The calculation.** For each SPX and SPXW option contract on a given day:

<p class="formula">GEX of one contract = gamma × open interest × 100 × S² × 0.01</p>

where S is the index level. The result is the dollar amount of index exposure dealers must buy or sell for a 1% index move. Total GEX is the sum over all calls minus the sum over all puts.

The minus sign carries the key assumption: on balance, customers buy puts and sell calls, so dealers hold long calls and short puts. Open interest does not show who holds each contract, so the assumption can be wrong on any given day. State it in your paper.

The **gamma flip** is the index level at which total GEX changes sign. Find it by recomputing every contract's gamma with your Black-Scholes function at index levels up to 5% above and below the current level, and locating where the total crosses zero.

**Data.** QuantConnect's US Index Option Universe dataset gives, for each SPX and SPXW contract and each day, the open interest, implied volatility and Greeks. Open interest is reported once a day, as of the previous close. Use 1 January 2018 to the end of the in-sample period. The options market grew over the period, so compare GEX across years in relative terms: divide it by the total dollar value of SPX option open interest, or use only its sign.

**Exercises.**

- **Notebook, week 8:** for one day, compute total GEX step by step for the 20 contracts nearest the index, then in code for the full chain. Plot GEX by strike. Then compute daily GEX for the whole period and plot it against the S&P 500 and the VIX. Compute the gamma flip on 20 dates.
- **Validation, week 8:** several firms publish S&P 500 GEX charts, among them SqueezeMetrics (the originator of the measure) and SpotGamma. Compare the shape and the sign changes of your series with a published chart, and explain the differences in method.
- **Strategy, week 9:** compare two backtests.
    a. The same-day short straddle from Hypothesis 1, every day.
    b. The same trade only on days when GEX at the previous close is positive.

## Hypothesis 2 (required): dealer gamma and index moves

> On days when GEX at the previous close is negative, the absolute move of the S&P 500 from open to close is larger than on days when GEX is positive.

| Item | Specification |
|---|---|
| Measurement | Split days by the sign of GEX at the previous close, and separately into five equal groups by GEX level. For each group, report the average absolute open-to-close move and the average same-day premium I − R from Hypothesis 1 |
| Decision rule | Support if the average absolute move on negative-GEX days exceeds that on positive-GEX days, and the average move falls from the lowest to the highest GEX group |
| What it teaches | Dealer hedging, market microstructure, and how to test a measure that rests on an assumption you cannot observe |

**Check:** dealers are short gamma and the index falls 1%. What must they do, and how does that affect the index?

## Core volatility strategies (week 10)

Run the main volatility strategies in one framework, so they compare like for like. You built most of them in the building blocks; reuse that code.

| # | Strategy | Position | Public benchmark |
|---|---|---|---|
| 1 | Put-write | Sell the monthly at-the-money SPY put, with cash set aside to cover it | Cboe S&P 500 PutWrite Index (PUT) |
| 2 | Covered call | Hold SPY; sell the monthly at-the-money call | Cboe S&P 500 BuyWrite Index (BXM) |
| 3 | Short strangle | Sell the monthly 16-delta put and 16-delta call | — |
| 4 | Iron condor | Strategy 3, plus a bought 5-delta put and 5-delta call to cap the loss | — |
| 5 | Delta-hedged short straddle | Sell the monthly at-the-money straddle; offset its delta daily with SPY | — |
| 6 | Protective put | Hold SPY; buy the monthly put with a strike 5% below the SPY price | — |
| 7 | Same-day short straddle | Sell the 10:00 at-the-money SPXW straddle every day (Hypothesis 1) | — |

**Rules.** Use the period from 1 January 2018 to the end of the in-sample period, the position-size rule from the building blocks, and fills at the bid and ask with QuantConnect's Interactive Brokers fee model.

**Report for each strategy:**

1. Annual return and annual volatility.
2. Sharpe ratio: annual return above the Treasury bill rate, divided by annual volatility.
3. Maximum drawdown and worst month.
4. Correlation of monthly returns with SPY.
5. Return in three stress periods: February 2018, 20 February to 23 March 2020, and calendar year 2022.

**Validation.** Compare strategies 1 and 2 with the published Cboe PUT and BXM index returns over the same period (cboe.com). Explain any gap: the Cboe indexes use SPX options and hold Treasury bills as collateral.

**Question to answer:** which strategies earn the volatility risk premium, which ones pay it, and what did each one's worst period look like?

**Check:** why does the protective put lose money in most years, and in which periods does it earn the cost back?

## Optional extensions (only after week 10)

1. **Fed decision days.** Does the same-day premium differ on days with a scheduled Federal Reserve decision at 14:00? About 8 such days fall in each year, so the sample is small.
2. **Time of day.** Is the premium per hour of remaining life larger for straddles sold at 10:00 than at 13:00 or 15:00?
3. **Pinning.** On expiry days, does the S&P 500 close nearer the strike with the largest open interest than a random nearby strike? Your GEX dataset holds the open interest you need.

# Method rules

Block 8 introduces these rules in week 4. All seven apply from week 4 onward.

1. **Pre-register.** Before you compute any result, commit to your repository the hypothesis, data, period, measurement and decision rule. The commit date records the order.
2. **Hold back data.** The in-sample period ends 12 months before the latest available data. Keep those 12 months untouched. You examine the held-back period once, in week 11, with the final rules, for all three research parts.
3. **Count your variations.** Record every rule variation you test (entry time, strikes, filters). Report the number in the paper. Ten variations tested and the best one reported is a weaker result than one rule tested once.
4. **Use quotes, not trades.** Sell at the bid and buy at the ask. Value positions at the mid. Add commissions and exchange fees per contract (use QuantConnect's Interactive Brokers fee model as a starting point).
5. **Check timestamps.** QuantConnect bars are stamped at the end of the bar. Confirm, for one day by hand, that the 10:00 prices you use were available at 10:00 and not later. Use only GEX from the previous close to decide a trade.
6. **Check one day by hand.** For one day, recompute every number step by step in a separate notebook cell from the raw data and compare it with your code. QuantConnect's terms forbid taking its data off the platform, so do the check inside QuantConnect.
7. **Report every number with its period.** "From 1 June 2022 to 31 December 2025 (n = 900 trading days)": the count here is an example; use your own.

# 12-week plan

| Week | Dates (2027) | Work | Committed result |
|---|---|---|---|
| 1 | 4–10 Jan | Setup; QuantConnect Boot Camp; Blocks 1–2; Natenberg ch. 1–3 | Public repository; Blocks 1–2: notebooks, backtests, results notes |
| 2 | 11–17 Jan | Blocks 3–4; Natenberg ch. 4–6 | Blocks 3–4; CV entry |
| 3 | 18–24 Jan | Blocks 5–6; Natenberg ch. 7–9 | Blocks 5–6; first day checked by hand |
| 4 | 25–31 Jan | Blocks 7–8; readiness check with Marco | Blocks 7–8; pre-registration of Hypothesis 1 |
| 5 | 1–7 Feb | Build the daily same-day option dataset: one month first, then the in-sample period; fix data problems | Dataset with a data-problems note |
| 6 | 8–14 Feb | Test Hypothesis 1 | `hypothesis_1.ipynb`; first result in the weekly log |
| 7 | 15–21 Feb | Same-day straddle backtest with bid-ask fills, fees and margin; check it against the notebook | Same-day backtest |
| 8 | 22–28 Feb | Market maker gamma: GEX by hand for one day, daily GEX series, gamma flip, validation; pre-register Hypothesis 2 | `gex.ipynb`; GEX chart |
| 9 | 1–7 Mar | Test Hypothesis 2; GEX-filtered same-day backtest | `hypothesis_2.ipynb`; backtest |
| 10 | 8–14 Mar | Evaluate the seven core volatility strategies; compare with Cboe PUT and BXM | Strategy comparison table |
| 11 | 15–21 Mar | Formal significance tests; robustness; run the held-back 12 months once; paper draft | Held-back results, reported whatever they show; paper draft |
| 12 | 22–28 Mar | Final paper; repository README; CV result lines; mock interview with Marco | Paper PDF; final README |

# What a strong result looks like

A strong project is not one that finds a profitable strategy. It is one where:

1. Each question is precise and was written down before the data was examined.
2. The data is clean, and its problems are documented.
3. Every number has a period, a sample size and a cost assumption.
4. The held-back year was tested once and reported whatever it showed.
5. You can explain every line of code and every number without notes.

A finding that a premium disappears after costs is as valuable on a CV as a finding that it survives.

# What you can do at the end of 12 weeks

1. Explain every Greek, first and second order, and how each one moves near expiry.
2. Explain how market makers hedge, what long and short gamma do to index moves, and what GEX measures and assumes.
3. Compute a daily GEX index for the S&P 500 in QuantConnect, and the gamma flip level.
4. Evaluate a volatility strategy on return, risk, stress periods and costs, and compare it with a public benchmark.
5. Present one research paper with three results: the same-day premium, the effect of dealer gamma, and the strategy comparison.

# Questions to answer in your paper

1. How large is the same-day volatility premium on SPX, in index points and in percent?
2. Who is on the other side of the trade, and why do they accept paying it?
3. What share of the premium does the bid-ask spread consume?
4. Does the sign of dealer gamma change how much the index moves, and the size of the same-day premium?
5. Which core volatility strategies earn the volatility risk premium, and what are their worst periods?
6. Did the results hold in the held-back year?

# References

- Bakshi, G. and Kapadia, N. (2003). "Delta-Hedged Gains and the Negative Market Volatility Risk Premium." *Review of Financial Studies* 16(2).
- Bandi, F., Fusari, N. and Renò, R. (2023). "0DTE Option Pricing." Working paper, SSRN.
- Barbon, A. and Buraschi, A. (2021). "Gamma Fragility." Working paper.
- Carr, P. and Wu, L. (2009). "Variance Risk Premiums." *Review of Financial Studies* 22(3).
- Cboe Global Markets (2026). "Cboe Global Markets Reports Trading Volume for December and Full Year 2025." Press release.
- Cboe Global Markets (2022). "Cboe to Add Tuesday and Thursday Expirations for SPX Weeklys Options." Press release, 13 April 2022.
- Dim, C., Eraker, B. and Vilkov, G. (2024). "0DTEs: Trading, Gamma Risk and Volatility Propagation." Working paper, SSRN.
- Natenberg, S. (2015). *Option Volatility and Pricing*, 2nd edition. McGraw-Hill.
- Ni, S. X., Pearson, N. D., Poteshman, A. M. and White, J. (2021). "Does Option Trading Have a Pervasive Impact on Underlying Stock Prices?" *Review of Financial Studies* 34(4).
- QuantConnect. US Index Options and US Index Option Universe datasets, and index options documentation, quantconnect.com/docs/v2.
- SqueezeMetrics (2017). "Gamma Exposure (GEX)." White paper, squeezemetrics.com.

*This brief is for education. It contains no investment advice. Every result produced under it is a backtest on historical data and does not show future returns.*
