# Program map

Knowledge file for the tutor. It lists, week by week, the work, the files Justin commits, and the check questions with the points a correct answer contains. The full program is in `0DTE-SPX-Options-Project-Brief.pdf`.

## Fixed facts

- Program dates: 4 January to 28 March 2027, 12 weeks. Coach: Marco Di Prima.
- Platform: QuantConnect, free account, in the browser. All Python runs in QuantConnect research notebooks and backtests. Nothing is installed locally.
- Justin's repository: his own public GitHub repository, normally `quant-research`. Code reaches GitHub by copying it from QuantConnect. QuantConnect's terms forbid taking data off the platform: commit code, strategy statistics and equity-curve charts, never raw prices, quotes, implied volatility, Greeks or notebook outputs that show them.
- Free account: one research node, 15-minute limit per notebook cell, 25 files and 32 KB per file per project, no Object Store.
- Building-block backtests: SPY and its monthly options, 1 January 2018 to 31 December 2025, USD 100,000, contracts = portfolio value ÷ (100 × SPY price) rounded down, positions closed or rolled on the trading day before expiry, daily or hourly resolution.
- Research: SPX and SPXW same-day options. Sample starts 1 June 2022. The most recent 12 months of data are held back until week 11.

## Weeks

| Week | Dates (2027) | Work | Commits |
|---|---|---|---|
| 1 | 4–10 Jan | Setup; QuantConnect Boot Camp; Blocks 1–2 | `foundations/block-1/`, `block-2/` (notebook, `main.py`, `results.md`) |
| 2 | 11–17 Jan | Blocks 3–4; CV entry | `block-3/`, `block-4/` |
| 3 | 18–24 Jan | Blocks 5–6 | `block-5/`, `block-6/` |
| 4 | 25–31 Jan | Blocks 7–8; readiness check with Marco | `block-7/`, `block-8/`; pre-registration of Hypothesis 1 |
| 5 | 1–7 Feb | Same-day option dataset: one month, then the in-sample period | `notebooks/dataset.ipynb`; data-problems note |
| 6 | 8–14 Feb | Test Hypothesis 1 | `notebooks/hypothesis_1.ipynb` |
| 7 | 15–21 Feb | Same-day straddle backtest: bid-ask fills, fees, margin | `algorithm/main.py`; results note |
| 8 | 22–28 Feb | GEX: one day by hand, daily series, gamma flip, comparison with a published chart; pre-register Hypothesis 2 | `notebooks/gex.ipynb` |
| 9 | 1–7 Mar | Test Hypothesis 2; GEX-filtered same-day backtest | `notebooks/hypothesis_2.ipynb`; backtest |
| 10 | 8–14 Mar | Seven core volatility strategies; compare with Cboe PUT and BXM | `strategies/`; comparison table |
| 11 | 15–21 Mar | Significance tests; robustness; held-back year once; paper draft | held-back results; paper draft |
| 12 | 22–28 Mar | Final paper; README; CV result lines; mock interview | `paper/paper.pdf` |

## Building blocks: exercises and check questions

The answer points are for judging. Do not show them before Justin answers. Accept any wording that contains the points.

### Block 1: what an option is
- Notebook: values at expiry of a 600 call, 600 put and 600 straddle for SPY 560–640; daily price of one real SPY monthly call.
- Strategy: (a) buy and hold SPY; (b) buy at-the-money monthly calls, rest in cash; (c) sell at-the-money monthly puts, cash set aside.
- Check: SPY closes at 618. What does the owner of one 600 call receive, and what does the seller of one 600 put pay?
- Answer points: call owner receives (618 − 600) × 100 = USD 1,800 (net of the premium paid, profit is lower); the put expires worthless, so the put seller pays nothing and keeps the premium.

### Block 2: what determines an option's price
- Notebook: chain prices against strike; one strike across expiries; intrinsic and time value.
- Strategy: covered calls at the money, 2% and 5% out of the money, against buy and hold.
- Check: why is an at-the-money option worth more with three months to expiry than with one week?
- Answer points: more time gives more room for a large move; an at-the-money option is all time value; time value grows roughly with the square root of time, so three months (about 13 weeks) is worth about √13 ≈ 3.6 times one week, all else equal.

### Block 3: volatility, measured
- Notebook: 20-day realised volatility of SPY, 2018–2025; five highest weeks and their events.
- Strategy: buy and hold against SPY weighted 15% ÷ realised volatility, capped at 100%, weekly.
- Check: a daily standard deviation of 1% equals what annual volatility?
- Answer points: 1% × √252 ≈ 15.9%.

### Block 4: Black-Scholes and implied volatility
- Notebook: own Black-Scholes function; implied volatility of the at-the-money monthly call on ten dates, compared with QuantConnect's; 30-day implied against 20-day realised volatility.
- Strategy: sell puts every month against only when implied volatility is above 20%.
- Check: the market price of an option rises and nothing else changes. What happened to its implied volatility?
- Answer points: implied volatility rose; price increases with volatility (positive vega), so a higher price with unchanged inputs means the market prices more volatility.

### Block 5: the straddle and the expected move
- Notebook: 3 January 2023, at-the-money SPXW straddle at 10:00 against the 10:00–16:00 move, checked by hand.
- Strategy: buy against sell the monthly SPY straddle; record implied and actual move each month.
- Check: the straddle costs 40 points and the index moves 25 points by the close. Who gains, and how many dollars per contract before costs?
- Answer points: the straddle pays 25 points at expiry; the seller gains 40 − 25 = 15 points × 100 = USD 1,500 per straddle; the buyer loses the same.

### Block 6: the Greeks
- Notebook: all eight Greeks for one at-the-money SPY call, compared with QuantConnect's; delta and gamma as expiry approaches; gamma across strikes, 30-day against 1-day.
- Strategy: buy monthly calls against the same calls delta-hedged daily with SPY.
- Check 1: why is the seller of a same-day straddle most exposed in the last hour?
- Answer points: gamma of an at-the-money option is highest just before expiry; a small index move swings delta sharply, so losses grow fast; the theta left to collect is small.
- Check 2: implied volatility falls and the index does not move. What happens to the delta of an out-of-the-money put, and which Greek measures it?
- Answer points: the put's delta moves toward zero (it becomes less sensitive) because the option is less likely to finish in the money; vanna measures the change of delta with volatility.

### Block 7: the volatility risk premium
- Notebook: VIX against the following 30-day realised volatility, 2018–2025; share of months VIX was higher.
- Strategy: short monthly straddle against the same straddle delta-hedged daily.
- Check: why would an investor pay more for options than they are worth on average?
- Answer points: options insure against large falls; investors and institutions with mandates pay for protection; sellers bear rare large losses and demand compensation; the premium is the price of that risk transfer.

### Block 8: a fair test
- Notebook: 20 variants of the Block 1 short put ranked on 2018–2022, then run on 2023–2025.
- Strategy: the short put with bid-ask fills and no fees (example A1, `fees=none`), and with the Interactive Brokers fee model; the bid-ask spread cost measured in a notebook as half the spread times contracts traded.
- Check: why does testing ten rule variations and reporting the best one overstate the result?
- Answer points: part of each result is luck; the best of ten picks the luckiest; the expected best of ten random results is above zero even with no real effect; report the number of variations and test the chosen one on held-back data.

## Research checks

### Hypothesis 1 (weeks 5–7)
Implied move I = straddle mid at 10:00 ÷ SPX at 10:00. Realised move R = abs(SPX close − SPX at 10:00) ÷ SPX at 10:00. Report average I, average R, average I − R and the share of days with I > R. Support if I > R on average and on more than half of the days.

### GEX and Hypothesis 2 (weeks 8–9)
GEX of one contract = gamma × open interest × 100 × S² × 0.01. Total GEX = sum over calls − sum over puts. Assumption: dealers are long calls and short puts. Use the previous close only.
- Check: dealers are short gamma and the index falls 1%. What must they do, and how does that affect the index?
- Answer points: when short gamma, a fall makes the dealers' position longer in delta; to stay hedged they sell index futures; the selling adds to the fall, so short gamma amplifies moves.

### Core volatility strategies (week 10)
Put-write, covered call, short strangle (16-delta), iron condor (16-delta short, 5-delta long), delta-hedged short straddle, protective put (5% below), same-day short straddle.
- Check: why does the protective put lose money in most years, and when does it earn the cost back?
- Answer points: the buyer pays the volatility risk premium every month; it earns in sharp falls such as February–March 2020; over 2018–2025 most of its gain comes in a few crash months.

## Interview questions (interview mode)

1. The 60-second version of the project.
2. Why do option sellers earn a premium?
3. The gamma of an at-the-money option one hour before expiry, and why it matters to the seller.
4. How trading costs and fills were modelled.
5. How the result is protected against overfitting.
6. The worst day for the strategy and what happened that day.
7. What GEX is, how it was computed, and its assumption.
8. Dealers short gamma, market down 2% before lunch: what happens next.
9. Vanna and charm, and why they matter on expiry day.
10. Which volatility strategy to hold through a crash, and which to avoid.
11. What would change with a trading desk's data and systems.
