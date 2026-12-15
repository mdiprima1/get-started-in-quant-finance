# Code examples for the program

These are QuantConnect Python examples for the program's recurring tasks. Start from the matching example and change only what the task requires. Every example uses the current PEP8 API (`snake_case`).

Status of each example:
- **Tested**: run in a QuantConnect research notebook on 15 December 2026; the output matched a hand check.
- **Backtest pending**: compiled into a QuantConnect project; a test backtest is scheduled. Until it is marked tested, tell Justin to run a short backtest first and read the order list.

| Example | Task | Building block or part | Status |
|---|---|---|---|
| R1 | SPY daily history and 20-day realised volatility | Block 3 | Tested |
| R2 | One day of same-day SPXW options: straddle at 10:00, implied and realised move | Block 5, Hypothesis 1 | Tested |
| R3 | Daily option universe: open interest, implied volatility, Greeks | Blocks 4 and 6, GEX | Tested |
| R4 | GEX for one day | GEX | Tested |
| R5 | Daily GEX series, built month by month | GEX, Hypothesis 2 | Tested |
| R6 | VIX history; SPY at-the-money implied volatility | Blocks 4 and 7 | Tested |
| A1 | Monthly SPY option strategies (buy and hold, long call, short put, covered call, straddles, strangle, iron condor, protective put) | Blocks 1, 2, 4, 5, 8; volatility strategies 1 to 4 and 6 | Backtest pending |
| A2 | Delta-hedged long call and short straddle | Blocks 6 and 7; volatility strategy 5 | Backtest pending |
| A3 | Same-day SPXW short straddle, optional GEX filter | Hypotheses 1 and 2; volatility strategy 7 | Backtest pending |
| A4 | Volatility-targeted SPY | Block 3 | Backtest pending |

Rules that apply to all examples:
1. QuantConnect's terms forbid exporting its data. Print counts and statistics; plot series; never paste raw prices, quotes, implied volatility or Greeks out of QuantConnect.
2. SPX and SPXW history timestamps are Chicago time and mark the end of each bar (see `quantconnect-lean-guide.md`, Part 0).
3. Use RAW prices for an option underlying.
4. The free account has no Object Store and a 15-minute limit per notebook cell.

---

# Research notebook examples

Run the cells in order in one notebook; later cells reuse objects from earlier ones.

## R1. SPY daily history and 20-day realised volatility (Block 3)

```python
import numpy as np
qb = QuantBook()
spy = qb.add_equity("SPY", Resolution.DAILY).symbol
hist = qb.history(spy, datetime(2018, 1, 1), datetime(2026, 1, 1), Resolution.DAILY)
close = hist.loc[spy]["close"]
ret = np.log(close).diff()
rv20 = ret.rolling(20).std() * np.sqrt(252)   # annualised with the square root of 252 trading days
print(len(close), close.index[0], close.index[-1])
print(rv20.describe())
rv20.plot(title="SPY 20-day realised volatility")
```

Adjusted prices are correct here: returns should include dividends. Options work (R6, A1) needs RAW prices.

## R2. One day of same-day SPXW options (Block 5, Hypothesis 1)

```python
spx = qb.add_index("SPX", Resolution.MINUTE).symbol
spxw = qb.add_index_option(spx, "SPXW", Resolution.MINUTE)
spxw.set_filter(lambda u: u.strikes(-10, 10).expiration(0, 0))
day = datetime(2023, 1, 3)
df = qb.option_history(spxw.symbol, day, day + timedelta(1), Resolution.MINUTE).data_frame
h = qb.history(spx, day, day + timedelta(1), Resolution.MINUTE)

# SPX/SPXW timestamps are Chicago time and mark the END of each bar.
t_entry = datetime(2023, 1, 3, 9, 0)    # bar ending 09:00 Chicago = 10:00 New York
t_close = datetime(2023, 1, 3, 15, 0)   # bar ending 15:00 Chicago = 16:00 New York
spx_close = h.loc[spx]["close"]
s0, s1 = spx_close.loc[t_entry], spx_close.loc[t_close]

snap = df.xs(t_entry, level="time").reset_index()
snap = snap[snap["strike"].astype(str) != ""].copy()        # drop the rows of the underlying
snap["expiry"] = pd.to_datetime(snap["expiry"])
snap = snap[snap["expiry"].dt.date == t_entry.date()]       # keep only contracts expiring today
snap["strike"] = snap["strike"].astype(float)
snap["type"] = snap["type"].astype(str)
snap["mid"] = (snap["bidclose"] + snap["askclose"]) / 2
k = snap.loc[(snap["strike"] - s0).abs().idxmin(), "strike"]
atm = snap[snap["strike"] == k].set_index("type")
straddle_mid, straddle_bid = atm["mid"].sum(), atm["bidclose"].sum()
I, R = straddle_mid / s0, abs(s1 - s0) / s0
print(f"implied move {I:.4%}  realised move {R:.4%}  I-R {I - R:.4%}")
```

Test result, 3 January 2023: implied move 0.77%, realised move 0.20%. The ATM strike was 3,830. The check is the same calculation done step by step in a separate cell.

For the full dataset (week 5), loop over trading days, keep one row per day (date, I, R, straddle bid and ask), and never keep the minute frames.

## R3. Daily option universe with open interest, implied volatility and Greeks (Blocks 4 and 6, GEX)

```python
spx_d = qb.add_index("SPX", Resolution.DAILY).symbol
opt_spx = qb.add_index_option(spx_d, Resolution.DAILY)            # standard monthly SPX
opt_spxw = qb.add_index_option(spx_d, "SPXW", Resolution.DAILY)   # weeklies and dailies
u = qb.history(opt_spxw.symbol, datetime(2024, 3, 1), datetime(2024, 3, 5), flatten=True)
print(u.shape, u.index.names)
print(u.columns.tolist())
# ['close','delta','gamma','high','impliedvolatility','low','open','openinterest','rho','theta','underlying','value','vega','volume']
```

Each row is stamped with the time its data becomes available: the row at 2024-03-02 holds the 1 March close.

## R4. GEX for one day (GEX, week 8)

```python
def chain_frame(canonical, start, end):
    df = qb.history(canonical, start, end, flatten=True)
    if df.empty:
        return df
    df = df.reset_index()
    sym = df["symbol"]
    df["strike"] = [s.id.strike_price for s in sym]
    df["expiry"] = [s.id.date for s in sym]
    df["is_call"] = [s.id.option_right == OptionRight.CALL for s in sym]
    return df[["time", "symbol", "strike", "expiry", "is_call", "openinterest", "gamma", "impliedvolatility"]]

def gex_by_day(chains, spot):
    # GEX of one contract = gamma x open interest x 100 x S^2 x 0.01
    # Calls count +, puts count -: the assumption that dealers are long calls and short puts.
    c = chains.copy()
    c["S"] = c["time"].map(spot)
    sign = np.where(c["is_call"], 1.0, -1.0)
    c["gex"] = sign * c["gamma"] * c["openinterest"] * 100 * c["S"] ** 2 * 0.01
    return c.groupby("time")["gex"].sum()

start, end = datetime(2024, 3, 1), datetime(2024, 3, 5)
chains = pd.concat([chain_frame(opt_spx.symbol, start, end), chain_frame(opt_spxw.symbol, start, end)])
px = qb.history(spx_d, start - timedelta(7), end, Resolution.DAILY).loc[spx_d]["close"]
spot = {t: px[px.index < t].iloc[-1] for t in chains["time"].unique()}   # the close the row describes
g = gex_by_day(chains, spot)
print((g / 1e9).round(2))   # USD billions of index exposure per 1% move
```

Test result: GEX for the 1 March 2024 close was USD 53 billion per 1% move, from 21,128 contracts. Published GEX figures use different scalings; compare the shape and sign changes, not the level.

## R5. Daily GEX series, month by month (GEX, Hypothesis 2)

```python
def gex_series(first, last):
    px = qb.history(spx_d, first - timedelta(10), last, Resolution.DAILY).loc[spx_d]["close"]
    out, m = [], datetime(first.year, first.month, 1)
    while m < last:
        nxt = datetime(m.year + (m.month // 12), m.month % 12 + 1, 1)
        ch = pd.concat([chain_frame(opt_spx.symbol, m, nxt), chain_frame(opt_spxw.symbol, m, nxt)])
        if not ch.empty:
            spot = {t: px[px.index < t].iloc[-1] for t in ch["time"].unique()}
            out.append(gex_by_day(ch, spot))
        m = nxt
    return pd.concat(out).sort_index()

g2024 = gex_series(datetime(2024, 1, 1), datetime(2025, 1, 1))   # one year per cell: about 3 minutes
(g2024 / 1e9).plot(title="SPX GEX, USD bn per 1% move")
```

Test result: one month (March 2024) took 15 seconds and gave 20 daily values; GEX fell from USD 28.5 billion to 1.7 billion across the 15 March monthly expiry, as expected when large open interest expires. Run one year per cell and combine the years with `pd.concat`. The free account has no Object Store, so rebuild the series at the start of each session or keep the notebook open.

## R6. VIX history and SPY at-the-money implied volatility (Blocks 4 and 7)

```python
vix = qb.add_index("VIX", Resolution.DAILY).symbol
v = qb.history(vix, datetime(2018, 1, 1), datetime(2026, 1, 1), Resolution.DAILY).loc[vix]["close"]

# RAW prices: adjusted SPY prices sit below the traded price and select the wrong strike.
spy_d = qb.add_equity("SPY", Resolution.DAILY, data_normalization_mode=DataNormalizationMode.RAW).symbol
spy_opt = qb.add_option(spy_d, Resolution.DAILY)
su = qb.history(spy_opt.symbol, datetime(2024, 1, 2), datetime(2024, 1, 4), flatten=True).reset_index()
su["strike"] = [s.id.strike_price for s in su["symbol"]]
su["expiry"] = [s.id.date for s in su["symbol"]]
su["is_call"] = [s.id.option_right == OptionRight.CALL for s in su["symbol"]]
day0 = su["time"].min()
d = su[su["time"] == day0].copy()
s = qb.history(spy_d, datetime(2023, 12, 20), day0, Resolution.DAILY,
               data_normalization_mode=DataNormalizationMode.RAW).loc[spy_d]["close"].iloc[-1]
d["dte"] = (d["expiry"] - day0).dt.days
d = d[(d["dte"] >= 25) & (d["dte"] <= 35) & d["is_call"]]
atm = d.loc[(d["strike"] - s).abs().idxmin()]
print(day0, "strike", atm["strike"], "expiry", atm["expiry"].date(),
      "IV", round(atm["impliedvolatility"], 4), "delta", round(atm["delta"], 3))
```

Test result: on the 2 January 2024 close the at-the-money call (strike 472.5, expiry 2 February 2024) had implied volatility 9.9% and delta 0.51. With adjusted prices the same code picked strike 458 with delta 0.82.

---

# Backtest examples

Each example is one `main.py`. Strategies are chosen with parameters: set them in the project's parameter panel, or change the default inside `self.get_parameter(...)`.

## A1. Monthly SPY option strategies

```python
# region imports
from AlgorithmImports import *
# endregion


class MonthlySpyOptionStrategies(QCAlgorithm):
    """Example A1 (Blocks 1, 2, 4, 5, 8; volatility strategies 1-4 and 6).

    One algorithm, many strategies: choose one with the parameter "strategy".
      buy_hold        hold SPY
      long_call       buy at-the-money monthly calls, rest in cash
      short_put       sell at-the-money monthly puts, cash set aside (put-write)
      covered_call    hold SPY, sell monthly calls "otm" percent above the price (0 = at the money)
      long_straddle   buy the at-the-money monthly straddle
      short_straddle  sell the at-the-money monthly straddle
      short_strangle  sell the 16-delta put and 16-delta call
      iron_condor     short strangle plus bought 5-delta wings
      protective_put  hold SPY, buy monthly puts "otm" percent below the price
    Other parameters: "otm" (percent, default 0), "min_iv" (sell only if at-the-money IV is above it, default 0),
    "fees" ("ib" or "none").
    Size: contracts = portfolio value / (100 x SPY price), rounded down. Options are closed on the trading day
    before expiry (SPY options settle into shares) and re-opened the next trading day.
    """

    def initialize(self) -> None:
        self.set_start_date(2018, 1, 1)
        self.set_end_date(2025, 12, 31)
        self.set_cash(100_000)
        self.settings.seed_initial_prices = True  # lets us order a contract in the step we add it
        self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
        if self.get_parameter("fees", "ib") == "none":
            self.add_security_initializer(lambda security: security.set_fee_model(ConstantFeeModel(0)))

        self._strategy = self.get_parameter("strategy", "short_put")
        self._otm = float(self.get_parameter("otm", "0")) / 100
        self._min_iv = float(self.get_parameter("min_iv", "0")) / 100

        # RAW prices: strikes are raw prices, so the underlying must be raw too.
        self._spy = self.add_equity("SPY", Resolution.HOUR,
                                    data_normalization_mode=DataNormalizationMode.RAW).symbol
        self.set_benchmark(self._spy)
        self._expiry = None  # expiry of the options we hold

        # One decision per day, 30 minutes after the open. No work on every bar.
        self.schedule.on(self.date_rules.every_day(self._spy),
                         self.time_rules.after_market_open(self._spy, 30),
                         self._daily)

    def _daily(self) -> None:
        # 1. Close options on the trading day before expiry.
        if self._expiry is not None and (self._expiry.date() - self.time.date()).days <= 1:
            for holding in self.portfolio.values():
                if holding.invested and holding.symbol.security_type == SecurityType.OPTION:
                    self.liquidate(holding.symbol, tag="close before expiry")
            self._expiry = None
            return  # re-open tomorrow, on the next monthly expiry

        # 2. Buy and hold needs no options.
        if self._strategy == "buy_hold":
            if not self.portfolio[self._spy].invested:
                self.set_holdings(self._spy, 1.0)
            return

        if self._expiry is not None:
            return  # options already open

        self._open_month()

    def _open_month(self) -> None:
        price = self.securities[self._spy].price
        n = int(self.portfolio.total_portfolio_value / (100 * price))
        if n < 1:
            return

        # Daily snapshot of every listed contract, with the previous close's IV and Greeks.
        chain = [c for c in self.option_chain(self._spy)
                 if 20 <= (c.expiry.date() - self.time.date()).days <= 45]
        expiry = self._monthly_expiry(chain)
        if expiry is None:
            return
        chain = [c for c in chain if c.expiry == expiry]
        calls = [c for c in chain if c.right == OptionRight.CALL]
        puts = [c for c in chain if c.right == OptionRight.PUT]
        if not calls or not puts:
            return

        def nearest(contracts, target):
            return min(contracts, key=lambda c: abs(c.strike - target))

        def by_delta(contracts, target):
            return min(contracts, key=lambda c: abs(c.greeks.delta - target))

        atm_call, atm_put = nearest(calls, price), nearest(puts, price)
        if self._min_iv > 0 and atm_put.implied_volatility < self._min_iv:
            return  # Block 4: sell only when implied volatility is above the threshold

        orders = []  # (contract, quantity in contracts)
        s = self._strategy
        if s == "long_call":
            orders = [(atm_call, n)]
        elif s == "short_put":
            orders = [(atm_put, -n)]
        elif s == "covered_call":
            if not self.portfolio[self._spy].invested:
                self.market_order(self._spy, 100 * n)
            orders = [(nearest(calls, price * (1 + self._otm)), -n)]
        elif s == "long_straddle":
            orders = [(atm_call, n), (nearest(puts, atm_call.strike), n)]
        elif s == "short_straddle":
            orders = [(atm_call, -n), (nearest(puts, atm_call.strike), -n)]
        elif s == "short_strangle":
            orders = [(by_delta(calls, 0.16), -n), (by_delta(puts, -0.16), -n)]
        elif s == "iron_condor":
            orders = [(by_delta(calls, 0.16), -n), (by_delta(puts, -0.16), -n),
                      (by_delta(calls, 0.05), n), (by_delta(puts, -0.05), n)]
        elif s == "protective_put":
            if not self.portfolio[self._spy].invested:
                self.market_order(self._spy, 100 * n)
            orders = [(nearest(puts, price * (1 - self._otm)), n)]

        for contract, qty in orders:
            self.add_option_contract(contract.symbol, Resolution.HOUR)
            # Market orders fill at the ask when buying and at the bid when selling.
            self.market_order(contract.symbol, qty, tag=s)
        self._expiry = expiry

    def _monthly_expiry(self, chain):
        # SPY lists an expiry every weekday. The standard monthly expiry is the third Friday (day 15 to 21);
        # when that Friday is a holiday it moves to the Thursday before.
        expiries = sorted({c.expiry for c in chain if 15 <= c.expiry.day <= 21})
        fridays = [e for e in expiries if e.weekday() == 4]
        if fridays:
            return fridays[0]
        thursdays = [e for e in expiries if e.weekday() == 3]
        return thursdays[0] if thursdays else None

    def on_order_event(self, order_event: OrderEvent) -> None:
        if order_event.is_assignment:
            # Early assignment of a short SPY option turns into shares: return to the strategy's stock position.
            self.log(f"{self.time:%Y-%m-%d} assignment {order_event.symbol} {order_event.quantity}")
            target = 1.0 if self._strategy in ("covered_call", "protective_put") else 0.0
            self.set_holdings(self._spy, target)
```

## A2. Delta-hedged long call and short straddle

```python
# region imports
from AlgorithmImports import *
# endregion


class DeltaHedgedSpyOptions(QCAlgorithm):
    """Example A2 (Blocks 6 and 7; volatility strategy 5).

    Parameter "strategy": long_call (buy at-the-money monthly calls) or short_straddle (sell the at-the-money
    monthly straddle). Parameter "hedge": "on" offsets the option delta with SPY shares once a day, 30 minutes
    before the close; "off" leaves the position unhedged. Size: contracts = portfolio value / (100 x SPY price).
    Options are closed, and the hedge removed, on the trading day before expiry.
    """

    def initialize(self) -> None:
        self.set_start_date(2018, 1, 1)
        self.set_end_date(2025, 12, 31)
        self.set_cash(100_000)
        self.settings.seed_initial_prices = True
        self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
        self._strategy = self.get_parameter("strategy", "short_straddle")
        self._hedge = self.get_parameter("hedge", "on") == "on"

        self._spy = self.add_equity("SPY", Resolution.HOUR,
                                    data_normalization_mode=DataNormalizationMode.RAW).symbol
        self.set_benchmark(self._spy)
        self._legs = []       # option contract symbols we hold
        self._expiry = None

        self.schedule.on(self.date_rules.every_day(self._spy),
                         self.time_rules.after_market_open(self._spy, 30), self._open_or_close)
        if self._hedge:
            self.schedule.on(self.date_rules.every_day(self._spy),
                             self.time_rules.before_market_close(self._spy, 30), self._rehedge)

    def _open_or_close(self) -> None:
        if self._expiry is not None and (self._expiry.date() - self.time.date()).days <= 1:
            self.liquidate(tag="close before expiry")  # closes options and the share hedge
            self._legs, self._expiry = [], None
            return
        if self._expiry is not None:
            return
        price = self.securities[self._spy].price
        n = int(self.portfolio.total_portfolio_value / (100 * price))
        chain = [c for c in self.option_chain(self._spy)
                 if 20 <= (c.expiry.date() - self.time.date()).days <= 45 and 15 <= c.expiry.day <= 21]
        # Standard monthly expiry: third Friday, or the Thursday before when that Friday is a holiday.
        fridays = sorted({c.expiry for c in chain if c.expiry.weekday() == 4})
        thursdays = sorted({c.expiry for c in chain if c.expiry.weekday() == 3})
        expiry = fridays[0] if fridays else (thursdays[0] if thursdays else None)
        if n < 1 or expiry is None:
            return
        chain = [c for c in chain if c.expiry == expiry]
        strike = min(chain, key=lambda c: abs(c.strike - price)).strike
        call = next((c for c in chain if c.strike == strike and c.right == OptionRight.CALL), None)
        put = next((c for c in chain if c.strike == strike and c.right == OptionRight.PUT), None)
        if call is None or put is None:
            return
        legs = [(call, n)] if self._strategy == "long_call" else [(call, -n), (put, -n)]
        for contract, qty in legs:
            self.add_option_contract(contract.symbol, Resolution.HOUR)
            self.market_order(contract.symbol, qty, tag=self._strategy)
            self._legs.append(contract.symbol)
        self._expiry = expiry

    def _rehedge(self) -> None:
        if not self._legs:
            return
        # Intraday Greeks come from the option price model through the current slice.
        chain = self.current_slice.option_chains.get(self._legs[0].canonical)
        if chain is None:
            return
        deltas = {c.symbol: c.greeks.delta for c in chain}
        option_delta = 0.0  # in SPY shares
        for symbol in self._legs:
            holding = self.portfolio[symbol]
            if holding.invested and symbol in deltas:
                option_delta += holding.quantity * deltas[symbol] * 100
        target = int(round(-option_delta))
        trade = target - int(self.portfolio[self._spy].quantity)
        if abs(trade) >= 10:  # skip tiny re-hedges to limit costs
            self.market_order(self._spy, trade, tag="delta hedge")

    def on_order_event(self, order_event: OrderEvent) -> None:
        if order_event.is_assignment:
            self.log(f"{self.time:%Y-%m-%d} assignment {order_event.symbol} {order_event.quantity}")
```

## A3. Same-day SPXW short straddle with optional GEX filter

```python
# region imports
from AlgorithmImports import *
# endregion


class SpxwSameDayShortStraddle(QCAlgorithm):
    """Example A3 (Hypothesis 1 trading version; Hypothesis 2 GEX filter; volatility strategy 7).

    Each trading day at 10:00 New York, sell one at-the-money SPXW straddle that expires the same day, at the bid,
    and hold it to cash settlement at the close. No exit order: SPXW options are European and cash-settled.
    Parameter "gex_filter": "on" trades only when GEX at the previous close is positive.
    Parameters "start" and "end" (YYYY-MM-DD). Cash is USD 1,000,000 because one SPX contract controls
    100 x the index (about USD 500,000 at SPX 5,000) and a short straddle needs margin.
    """

    def initialize(self) -> None:
        start = datetime.strptime(self.get_parameter("start", "2023-01-01"), "%Y-%m-%d")
        end = datetime.strptime(self.get_parameter("end", "2023-12-31"), "%Y-%m-%d")
        self.set_start_date(start)
        self.set_end_date(end)
        self.set_cash(1_000_000)
        self.settings.seed_initial_prices = True
        self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
        self._gex_filter = self.get_parameter("gex_filter", "off") == "on"

        # SPX and SPXW live in the Chicago time zone; the algorithm stays in New York time,
        # so time_rules.at(10, 0) fires at 10:00 New York.
        self._spx = self.add_index("SPX", Resolution.MINUTE).symbol
        self.set_benchmark(self._spx)
        # Canonical symbols: no universe subscription, we only read daily chains with option_chain().
        self._spxw = Symbol.create_canonical_option(self._spx, "SPXW", Market.USA, "?SPXW")
        self._spx_monthly = Symbol.create_canonical_option(self._spx, Market.USA, "?SPX")
        self._gex = None

        if self._gex_filter:
            self.schedule.on(self.date_rules.every_day(self._spx), self.time_rules.at(9, 0), self._compute_gex)
        self.schedule.on(self.date_rules.every_day(self._spx), self.time_rules.at(10, 0), self._sell_straddle)

    def _compute_gex(self) -> None:
        # GEX of one contract = gamma x open interest x 100 x S^2 x 0.01; calls +, puts - (dealers long calls,
        # short puts). option_chain() gives the previous close's open interest and gamma, so no look-ahead.
        s = self.securities[self._spx].price  # before the open: the previous close
        if s <= 0:
            self._gex = None
            return
        total = 0.0
        for canonical in (self._spx_monthly, self._spxw):
            for c in self.option_chain(canonical):
                sign = 1.0 if c.right == OptionRight.CALL else -1.0
                total += sign * c.greeks.gamma * c.open_interest * 100 * s * s * 0.01
        self._gex = total
        self.plot("GEX", "USD bn per 1% move", total / 1e9)

    def _sell_straddle(self) -> None:
        if self._gex_filter and (self._gex is None or self._gex <= 0):
            return
        today = self.time.date()
        spot = self.securities[self._spx].price
        same_day = [c for c in self.option_chain(self._spxw) if c.expiry.date() == today]
        if not same_day or spot <= 0:
            return
        strike = min(same_day, key=lambda c: abs(c.strike - spot)).strike
        legs = [c for c in same_day if c.strike == strike]
        if len(legs) != 2:
            return
        for c in legs:
            self.add_index_option_contract(c.symbol, Resolution.MINUTE)
            self.market_order(c.symbol, -1, tag="0DTE short straddle")  # fills at the bid

    def on_order_event(self, order_event: OrderEvent) -> None:
        if order_event.status == OrderStatus.FILLED and order_event.is_assignment:
            self.debug(f"{self.time:%Y-%m-%d} settlement {order_event.symbol} {order_event.quantity}")
```

## A4. Volatility-targeted SPY

```python
# region imports
from AlgorithmImports import *
import math
# endregion


class VolatilityTargetedSpy(QCAlgorithm):
    """Example A4 (Block 3).

    Hold SPY with weight = target volatility / 20-day realised volatility, capped at 100%, rebalanced weekly.
    Parameter "target" in percent (default 15). Set "target" to 0 for buy and hold.
    """

    def initialize(self) -> None:
        self.set_start_date(2018, 1, 1)
        self.set_end_date(2025, 12, 31)
        self.set_cash(100_000)
        self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
        self._target = float(self.get_parameter("target", "15")) / 100
        self._spy = self.add_equity("SPY", Resolution.DAILY).symbol
        self.set_benchmark(self._spy)
        # Daily log returns in a rolling window; warm-up fills it before the first trade.
        self._returns = RollingWindow[float](20)
        self._last = None
        self.set_warm_up(30, Resolution.DAILY)
        self.schedule.on(self.date_rules.week_start(self._spy),
                         self.time_rules.after_market_open(self._spy, 30), self._rebalance)

    def on_data(self, slice: Slice) -> None:
        bar = slice.bars.get(self._spy)
        if bar is None:
            return
        if self._last:
            self._returns.add(math.log(bar.close / self._last))
        self._last = bar.close

    def _rebalance(self) -> None:
        if self.is_warming_up:
            return
        if self._target == 0:
            self.set_holdings(self._spy, 1.0)
            return
        if not self._returns.is_ready:
            return
        r = list(self._returns)
        mean = sum(r) / len(r)
        vol = math.sqrt(sum((x - mean) ** 2 for x in r) / (len(r) - 1)) * math.sqrt(252)
        weight = min(1.0, self._target / vol) if vol > 0 else 1.0
        self.set_holdings(self._spy, weight)
        self.plot("Exposure", "SPY weight", weight)
```

## Notes on the backtest examples

1. **Contract selection without a universe.** A1, A2 and A3 read the daily chain with `self.option_chain(...)` once a day and subscribe only to the contracts they trade with `add_option_contract` or `add_index_option_contract`. This is cheaper than a wide option universe. `self.settings.seed_initial_prices = True` lets the algorithm order a contract in the same step it subscribes to it.
2. **Greeks.** `option_chain()` gives the previous close's Greeks and implied volatility: correct for choosing contracts before the open, and free of look-ahead. A2 hedges with intraday Greeks from `self.current_slice.option_chains`.
3. **Fills and fees.** Market orders on options fill at the ask when buying and at the bid when selling. `set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)` applies Interactive Brokers fees. A1 with `fees=none` removes fees for Block 8.
4. **Expiry.** SPY options settle into shares, so A1 and A2 close them on the trading day before expiry. SPXW options settle in cash, so A3 holds them to the close.
5. **Block 8, mid-price comparison.** LEAN has no built-in mid-price fill. Measure the cost of the bid-ask spread in a notebook: half the spread times the number of contracts traded, summed over all trades.
