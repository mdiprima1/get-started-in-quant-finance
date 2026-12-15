# QuantConnect and LEAN: guide for the program tutor

This file tells the tutor how to write correct, efficient QuantConnect code in Python. It has four parts:

- **Part 0** lists facts confirmed by running code in QuantConnect on 15 December 2026. Part 0 overrides anything in Parts 1 to 3 that conflicts with it.
- **Part 1** covers algorithms (the LEAN engine): structure, time, data, scheduling, indicators, orders, reality modelling, limits.
- **Part 2** covers options: SPY equity options and SPX/SPXW index options, filters, chains, Greeks, strategies, expiry, margin, fees.
- **Part 3** covers research notebooks (QuantBook).

Parts 1 to 3 were compiled from the official documentation (quantconnect.com/docs/v2, fetched 15 December 2026) and the LEAN source on GitHub. Labels: `[DOC]` or VERIFIED means stated in the docs; `[SRC]` means read in the LEAN source; ADAPTED means assembled from documented calls; UNVERIFIED means not found. Never give Justin code that depends on an UNVERIFIED item without telling him to test it first.

When the tutor can browse the web, the full documentation index is at https://www.quantconnect.com/llms.txt, and every documentation page can be read as Markdown by adding `.md` to its URL.

---

# Part 0. Confirmed by test in QuantConnect (15 December 2026)

Each item was run in a QuantConnect research notebook. The code is in `code-examples.md`.

1. **SPX and SPXW timestamps are Chicago time.** The exchange time zone of SPX and SPXW is America/Chicago, while the notebook time zone is America/New_York. History data frames for SPX and SPXW carry Chicago timestamps: the first minute bar of 3 January 2023 is stamped 08:31, and the last 15:15. So 10:00 New York is the bar stamped 09:00, and the 16:00 New York close is the bar stamped 15:00. This overrides the statement in Part 3, section 1, that history times are New York for all assets here. SPY and other US equities are stamped in New York time.
2. **Bars are stamped with their end time.** The bar stamped 09:00 Chicago covers 08:59 to 09:00 Chicago (09:59 to 10:00 New York). Daily SPY bars are stamped 16:00.
3. **`option_history(...).data_frame` mixes in the underlying.** Rows for the underlying (SPX) appear with empty `expiry`, `strike` and `type` index values. Drop them before converting strikes to numbers. The index levels are `expiry, strike, type, symbol, time`; the columns include `bidclose`, `askclose`, `close` (the quote mid when quotes exist) and `volume`.
4. **A filter of `expiration(0, 0)` can still return more than one expiry in `option_history`.** On 3 January 2023 the frame held contracts expiring that day and the next. Always keep only contracts whose expiry date equals the trading day.
5. **The daily option universe works for SPX, SPXW and SPY.** `qb.history(option.symbol, start, end, flatten=True)` returns columns `close, delta, gamma, high, impliedvolatility, low, open, openinterest, rho, theta, underlying, value, vega, volume`, indexed by `time, symbol`. Strike, expiry and right come from the symbol: `symbol.id.strike_price`, `symbol.id.date`, `symbol.id.option_right`.
6. **Daily universe rows are stamped with the time the data becomes available.** The row stamped Saturday 2 March 2024 holds Friday 1 March close values; Monday's values are stamped Tuesday. To pair a row with the index level, use the last index close before the row's timestamp.
7. **One month of daily GEX for SPX plus SPXW took 15 seconds** in a research notebook (about 14,500 SPXW and several thousand SPX contracts per day). A full year takes about 3 minutes, so build multi-year series one year per cell to stay under the 15-minute cell limit.
8. **SPY prices are dividend-adjusted by default.** With the default, the SPY price on 3 January 2024 was 457.67 instead of the traded 472.65, so the "at-the-money" strike was about 3% in the money (delta 0.82). With `data_normalization_mode=DataNormalizationMode.RAW` the at-the-money call had delta 0.51. Always use RAW for an option underlying, in notebooks and algorithms.
9. **`option_chain()` objects.** `qb.option_chain(symbol)` (and `self.option_chain(symbol)` in algorithms) returns `OptionContract` objects with `expiry` (datetime), `strike` (float), `right`, `symbol`, `implied_volatility`, `open_interest`, `greeks` (with `delta`, `gamma`) and `close`. On 3 January 2024 it listed 7,734 SPY contracts and 13,894 SPXW contracts, 332 of them expiring that day.
10. **The free account cannot use the Object Store** (QuantConnect's cloud file storage; see Part 3, section 6). Keep results in memory and plot them.

## QuantConnect's data rules

QuantConnect's terms of service forbid exporting its data: prices, quotes, implied volatility, Greeks and open interest, in notebook outputs, logs, files, spreadsheets or screenshots of data tables. The tutor must:
- Print counts, shapes, date ranges and computed statistics, not raw data tables.
- Tell Justin to commit code and strategy results (statistics, equity-curve charts) to GitHub, never raw data or notebook outputs that show it.
- Do hand checks inside QuantConnect, in a separate notebook cell.

---

# Part 1. Algorithms (LEAN engine)


Scope: algorithms only (options are covered elsewhere). Python PEP8 (snake_case) API.
Source: official QuantConnect docs, fetched as `.md` pages on 2026-12-15 (all pages carry `modified: 2026-12-15`), plus three LEAN GitHub example files.
Convention: every rule below comes from the cited page. Anything not found in the docs is marked **UNVERIFIED**. Code is copied or minimally adapted from the docs.
Base URL: `https://www.quantconnect.com/docs/v2/writing-algorithms/` (shortened to `WA/` below). All pages also exist with a `.md` suffix.

Hard rules for the tutor (summary)
1. Only use API names that appear in this file. If a name is not here, say so and check the docs; do not guess.
2. Start every file with `from AlgorithmImports import *`; the class inherits only from `QCAlgorithm`.
3. Never place orders during warm-up; never call `history` in `on_data`; never use an indicator before `is_ready`.
4. Use `snake_case` for LEAN methods (`set_start_date`, `add_equity`, `on_data`). Do not emit PascalCase.

---------------------------------------------------------------------------------------------------

## 1. Algorithm structure

Rules
- `initialize` is the entry point; LEAN calls it once. Set dates, cash, subscriptions, warm-up, indicators, schedules there.
- Backtest dates are in the algorithm time zone. Default end date is yesterday. In live trading LEAN ignores start/end dates and `set_cash` (it uses the brokerage account).
- Default starting cash is $100,000 USD, account currency USD, margin account type.
- `set_account_currency` must be called before you add data.
- Do not override `post_initialize`. To know when the algorithm is ready to trade, define `on_warmup_finished` (runs even with no warm-up).
- `on_data(self, slice: Slice)` is the main data handler. All data for one moment arrives in one `Slice`. With fill-forward on (default) `on_data` fires regularly even without new trades.
- `on_order_event(self, order_event: OrderEvent)` receives every order state change. Do not place orders inside it (infinite-loop risk, docs recommendation).
- `on_end_of_algorithm` is the last step; use it for final stats, saving to the Object Store, a final log.
- `on_securities_changed(self, changes: SecurityChanges)` fires when universe members are added/removed. Backtest order events are processed synchronously after the data event; in live trading they are asynchronous.
- Event order per time step (backtest): scheduled events, then consolidation handlers, then `on_data`. Margin call events fire before data events. Order of the full list is in the event-handlers page.
- Keep a reference to the `Symbol` (`self.add_equity("SPY").symbol`) and use it to index the `Slice`.
- Set the benchmark with `set_benchmark`; if you pass a ticker you did not subscribe to, LEAN creates a US Equity subscription for it, so subscribe first.
- `set_name(...)` and `add_tag(...)` label a backtest (max 20 tags, 200 chars each).
- `self.get_parameter("name", default)` reads algorithm parameters (used in the docs' naming example).

Minimal complete algorithm (from LEAN `BasicTemplateAlgorithm.py`, current snake_case)
```python
from AlgorithmImports import *

class BasicTemplateAlgorithm(QCAlgorithm):
    def initialize(self):
        self.set_start_date(2013, 10, 7)
        self.set_end_date(2013, 10, 11)
        self.set_cash(100000)
        self.add_equity("SPY", Resolution.MINUTE)

    def on_data(self, data):
        if not self.portfolio.invested:
            self.set_holdings("SPY", 1)
```

Initialization toolbox (all from the Initialization page)
```python
self.set_start_date(2013, 1, 5)
self.set_end_date(2015, 1, 5)
self.set_cash(100000)
self.set_account_currency("USD")              # call before adding data
self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
self.set_benchmark("IBM")
self.set_time_zone("Europe/London")           # or TimeZones.CHICAGO; default is Eastern Time
self.set_warm_up(100, Resolution.DAILY)
self.set_name("Backtest Name")
self.add_tag("Momentum")
self.settings.seed_initial_prices = True
self.settings.automatic_indicator_warm_up = True
```
`self.set_benchmark(lambda x: 0)` sets a constant benchmark of 0 (docs).

Algorithm settings (property = default, all on `self.settings`)
- `automatic_indicator_warm_up = False`, `seed_initial_prices = False`, `daily_precise_end_time = True`.
- `free_portfolio_value_percentage = 0.0025` (buying-power buffer), `free_portfolio_value = 250`.
- `liquidate_enabled = True`, `minimum_order_margin_portfolio_percentage = 0.001`.
- `stale_price_time_span = timedelta(hours=1)`, `trading_days_per_year = 252`, `warm_up_resolution = None`.
- `rebalance_portfolio_on_insight_changes` / `rebalance_portfolio_on_security_changes` apply to framework algorithms.

Handlers that exist (from Event Handlers page)
```python
def on_data(self, slice: Slice) -> None: ...
def on_splits(self, splits: Splits) -> None: ...
def on_dividends(self, dividends: Dividends) -> None: ...
def on_delistings(self, delistings: Delistings) -> None: ...
def on_symbol_changed_events(self, symbol_changed_events: SymbolChangedEvents) -> None: ...
def on_securities_changed(self, changes: SecurityChanges) -> None: ...
def on_order_event(self, order_event: OrderEvent) -> None: ...
def on_end_of_day(self, symbol: Symbol) -> None: ...        # once per security per day
def on_warmup_finished(self) -> None: ...
def on_margin_call_warning(self) -> None: ...                # <5% margin remaining
def on_end_of_algorithm(self) -> None: ...
```
Canonical order-event handler (docs):
```python
def on_order_event(self, order_event: OrderEvent) -> None:
    order = self.transactions.get_order_by_id(order_event.order_id)
    if order_event.status == OrderStatus.FILLED:
        self.debug(f"{self.time}: {order.type}: {order_event}")
```
Docs: `order_event.tag`, `order_event.utc_time`, `order_event.order_fee.amount`, `order_event.fill_quantity` exist.

URLs: `WA/initialization.md`, `WA/key-concepts/event-handlers.md`, `WA/key-concepts/getting-started.md`, `WA/trading-and-orders/order-events.md`,
`https://raw.githubusercontent.com/QuantConnect/Lean/master/Algorithm.Python/BasicTemplateAlgorithm.py`

---------------------------------------------------------------------------------------------------

## 2. Time

Rules
- Bars have a `time` (start) and `end_time` (end); `bar.end_time = bar.time + bar.period`. LEAN hands the bar to the algorithm at its `end_time`, so no bar arrives before it was actually available (this is the anti look-ahead design).
- Consequence: when `on_data` receives the 9:30-9:31 minute bar, `self.time` is already 9:31. The close of an intraday bar is only known at the start of the next bar.
- Daily bars: emitted at market close (4:00 PM ET for US Equities) when `daily_precise_end_time` is True (default), otherwise at the following midnight. If you analyse Friday's daily bar and place an order, it is sent after the Friday close.
- `self.time` equals the Time Frontier. You cannot see data past it.
- Ticks are point values (`time == end_time`), are not filled forward.
- Fill-forward (default on): if a period has no ticks, LEAN re-emits the previous bar. Disabling it risks stale fills and zero volume.
- Time zones: algorithm time zone defaults to Eastern Time (`set_time_zone` to change). `self.time` is a naive `datetime` in the algorithm time zone. Data `time`/`end_time` are naive and in the exchange time zone. `self.utc_time` and `order_event.utc_time` are timezone-aware UTC. Subtracting naive from aware raises `TypeError`; store `self.utc_time` if you later subtract from an order event's `utc_time`.
- Exchange time zone: `self.securities[symbol].exchange.hours.time_zone`. LEAN converts every dataset to its exchange zone and synchronises to algorithm time. Time period consolidators work in the data/exchange zone, not the algorithm zone.
- History: DataFrame time index is in the exchange time zone, and per the Misconceptions page the `time` index in a Python history DataFrame maps to the bar `end_time`. History date ranges you pass are in the algorithm time zone.
- Extended hours: off by default. Enable per security with `extended_market_hours=True` or via `universe_settings.extended_market_hours`. You only get extended data with second/minute/tick resolution; hour and daily bars cover regular hours only. Extended data roughly doubles US Equity bar count (performance page). Market orders placed outside regular hours are converted to market-on-open (section 7).
- `on_end_of_day(self, symbol)` fires once per security per day.
- Orders are timestamped in UTC.

Examples (docs)
```python
# Slice access, safe pattern
def on_data(self, slice: Slice) -> None:
    if slice.contains_key(self._symbol) and slice[self._symbol]:
        data = slice[self._symbol]
    trade_bar = slice.bars.get(self._symbol)          # None if missing
    quote_bar = slice.quote_bars.get(self._symbol)    # None if missing

# Time zone facts
time_zone = self.securities[self._symbol].exchange.hours.time_zone
utc_time = self.utc_time

# Aware-vs-naive subtraction done correctly
def on_data(self, slice: Slice) -> None:
    if not self.portfolio.invested:
        self._order_utc_time = self.utc_time
        self.market_order(self._symbol, 1)

def on_order_event(self, order_event: OrderEvent) -> None:
    if order_event.status == OrderStatus.FILLED:
        time_to_fill = order_event.utc_time - self._order_utc_time
```
The `Slice` exposes `bars`, `quote_bars`, `ticks`, `splits`, `dividends`, `option_chains` (for options). Indexing `slice[symbol]` gives `TradeBar` for equities at minute/second resolution (docs). A `Slice` may lack your symbol even with fill-forward: always check.

URLs: `WA/key-concepts/time-modeling/periods.md`, `WA/key-concepts/time-modeling/timeslices.md`, `WA/key-concepts/time-modeling/time-zones.md`, `WA/historical-data/history-responses.md`, `https://www.quantconnect.com/docs/v2/cloud-platform/datasets/misconceptions.md`

---------------------------------------------------------------------------------------------------

## 3. Data subscriptions

Rules
- `self.add_equity(ticker, resolution, market=..., fill_forward=..., leverage=..., extended_market_hours=..., data_normalization_mode=...)` returns an `Equity` object; keep `.symbol`.
- Resolutions: `Resolution.TICK`, `SECOND`, `MINUTE`, `HOUR`, `DAILY`. Default for equities is `MINUTE`.
- US Equity data formats by resolution: Tick gives trade and quote ticks; Second and Minute give `TradeBar` and `QuoteBar`; Hour and Daily give `TradeBar` only.
- Prefer the coarsest resolution that answers the question (see section 6). A subscription costs about 5 MB RAM.
- Quote data: `QuoteBar` has `.bid`, `.ask`, and `.open/.high/.low/.close` as the mean of bid and ask. LEAN uses quotes in fill models to include spread cost.
- Indicator on an asset with `QuoteBar` data uses the mid price; on `TradeBar` data it uses the close.
- Default leverage on a margin account is 2x for equities; none on cash accounts. In live trading the brokerage sets it.
- `self.remove_security(symbol)` cancels open orders and liquidates holdings.
- Add benchmark/reference assets at a coarser resolution than the trading asset when you only need daily data.
- Subscribing and ordering in the same time step gives price zero / "no data" errors; use `seed_initial_prices` (section 8).

Data normalization (US Equity). Enum `DataNormalizationMode`: `RAW`, `ADJUSTED` (default), `SPLIT_ADJUSTED`, `TOTAL_RETURN`, `SCALED_RAW`.
- `ADJUSTED`: adjusted for splits and dividends; LEAN uses the entire split/dividend history, so a backtest gets the same adjusted prices regardless of end date. Backtests run before and after a new corporate action will therefore give different results.
- `RAW`: unadjusted prices. Splits: positions are adjusted by LEAN. Dividends: cash is added on the ex-dividend date (also for `SPLIT_ADJUSTED`). With `ADJUSTED`/`TOTAL_RETURN` the dividend is inside the price.
- `SCALED_RAW` is only for history requests: adjusts using the split/dividend history before the algorithm's current time. Use it to warm up indicators when you subscribe `RAW`.
- If you trade live or backtest with `RAW`, reset indicators and consolidators on splits and dividends and warm them up with `SCALED_RAW` history (code in section 5).
- Options need raw underlying data: the equity-option docs set the underlying to `DataNormalizationMode.RAW` so that the option strike prices and the underlying price are comparable. The Universe Settings page adds: "Equity Options require raw data". Options data itself is not adjusted for the underlying's splits and dividends. (Options detail belongs to the options reference.)
- Look-ahead warning from QC: adjusted prices can bias factor tests (research guide, Wang et al. 2014 cited). 

```python
self._symbol = self.add_equity("SPY", Resolution.DAILY).symbol
self._symbol = self.add_equity("SPY", data_normalization_mode=DataNormalizationMode.RAW).symbol
self.add_equity("SPY", fill_forward=False)
self.add_equity("SPY", extended_market_hours=True)
self._symbol = self.add_equity("SPY", leverage=3).symbol
```

Universe settings (set on `self.universe_settings` BEFORE `add_universe`; they are global)
| Property | Default |
|---|---|
| `resolution` | `Resolution.MINUTE` |
| `data_normalization_mode` | `DataNormalizationMode.ADJUSTED` |
| `fill_forward` | `True` |
| `extended_market_hours` | `False` |
| `minimum_time_in_universe` | `timedelta(1)` |
| `leverage` | `Security.NULL_LEVERAGE` |
| `asynchronous` | `False` |
| `schedule` (`self.universe_settings.schedule.on(date_rule)`) | daily selection |
```python
self.universe_settings.resolution = Resolution.DAILY
self.universe_settings.data_normalization_mode = DataNormalizationMode.RAW
self.universe_settings.extended_market_hours = True
self.universe_settings.asynchronous = True
self.universe_settings.schedule.on(self.date_rules.month_start())   # monthly selection
self.add_universe(self.universe.top(50))                            # 50 most liquid by dollar volume
```
Fundamental (filter-function) universe, copied from the docs; do not call `add_equity` inside the filter:
```python
def initialize(self) -> None:
    self.universe_settings.asynchronous = True
    self._universe = self.add_universe(self._fundamental_selection_function)

def _fundamental_selection_function(self, fundamental: List[Fundamental]) -> List[Symbol]:
    filtered = [f for f in fundamental if f.price > 10 and f.has_fundamental_data and not np.isnan(f.valuation_ratios.pe_ratio)]
    sorted_by_dollar_volume = sorted(filtered, key=lambda f: f.dollar_volume, reverse=True)[:100]
    sorted_by_pe_ratio = sorted(sorted_by_dollar_volume, key=lambda f: f.valuation_ratios.pe_ratio)[:10]
    return [f.symbol for f in sorted_by_pe_ratio]
```
Fundamentals can be NaN: filter NaN before sorting. In live trading, scheduled universes run around 8 AM ET.

Universe changes
```python
def on_securities_changed(self, changes: SecurityChanges) -> None:
    for security in changes.added_securities:
        self.debug(f"{self.time}: Added {security.symbol}")
    for security in changes.removed_securities:
        if security.invested:
            self.liquidate(security.symbol, "Removed from Universe")
```
Docs idea: attach per-security objects (indicators) on the `Security` in `on_securities_changed` (duck typing), e.g. `security.roc = self.roc(security, 21, Resolution.DAILY)`.

URLs: `WA/securities/asset-classes/us-equity/requesting-data.md`, `WA/securities/requesting-data.md`, `WA/universes/settings.md`, `WA/universes/key-concepts.md`, `WA/universes/equity/fundamental-universes.md`, `WA/universes/equity/liquidity-universes.md`, `WA/securities/asset-classes/us-equity/corporate-actions.md`, `WA/securities/asset-classes/equity-options/requesting-data/universes.md` (raw underlying), `WA/securities/asset-classes/us-equity/data-preparation.md`

---------------------------------------------------------------------------------------------------

## 4. Scheduled events

Rules
- `self.schedule.on(date_rule, time_rule, callback)`. More reliable and cheaper than checking the clock in `on_data`.
- Pass the method itself: `self._rebalance`, not `self._rebalance()`.
- Callback takes no arguments.
- The `Symbol` (or ticker string) you pass to a date/time rule only picks the trading calendar. One event per market is enough: loop over securities inside the callback. A string that is not subscribed is assumed to be a US Equity.
- `before_market_open`, `after_market_open`, `before_market_close`, `after_market_close` do not work for Crypto or custom data.
- Execution order each time step: scheduled events, consolidator handlers, then `on_data`. A `RollingWindow` that you fill in `on_data` does not yet contain the newest bar when a scheduled event runs.
- Backtest vs live: in backtests scheduled events run inside the main loop; an event set for 2:00 AM fires at the first bar (9:31 AM) when you only have regular-hours data. Several delayed events all firing then can hit the 10-minute timeout. In live trading they run in a separate thread at the exact wall-clock time, but minute bars arrive slightly after the top of the minute, so the latest price inside an event at 10:00:00 may be the 9:58-9:59 bar.
- Callback must finish within 10 minutes or the algorithm times out (use `train` for longer jobs).
- Stale-fill trap: daily data plus an intraday scheduled trade, or an event right at the open on an illiquid stock, produces stale fills.
- Remove an event with `self.schedule.remove(event)` (save the object `self.schedule.on` returned).

Date rules (`self.date_rules...`)
`on(year, month, day)`, `on(list_of_datetime)`, `every_day()`, `every_day(symbol)`, `every(days)` (LEAN example uses varargs: `every(DayOfWeek.MONDAY, DayOfWeek.FRIDAY)`), `month_start(days_offset=0)`, `month_start(symbol, days_offset=0)`, `month_end(...)`, `week_start(...)`, `week_end(...)`, `quarter_start/end(...)`, `year_start/end(...)`, `today`, `tomorrow`, `set_default_time_zone(tz)`. With a symbol the rule uses the first/last tradable date for that symbol (so holidays are handled); without one it is the calendar day.

Time rules (`self.time_rules...`)
`after_market_open(symbol, minutes_after_open=0, extended_market_open=False)`, `before_market_open(symbol, minutes_before_open=0, ...)`, `before_market_close(symbol, minutes_before_close=0, ...)`, `after_market_close(...)`, `every(timedelta)` (from midnight, regardless of market state), `at(hour, minute, second=0)`, `at(hour, minute, second, time_zone)`, `midnight`, `noon`, `now`, `set_default_time_zone(tz)`. Times are in the algorithm time zone unless given.

Examples (docs and LEAN `ScheduledEventsAlgorithm.py`)
```python
def initialize(self):
    # every trading day, 10 minutes after SPY open
    self.schedule.on(self.date_rules.every_day("SPY"), self.time_rules.after_market_open("SPY", 10), self._on_open)
    # 10 minutes before the close
    self.schedule.on(self.date_rules.every_day("SPY"), self.time_rules.before_market_close("SPY", 10), self._on_close)
    # first trading day of each month, 30 minutes after open
    self.schedule.on(self.date_rules.month_start("SPY"), self.time_rules.after_market_open("SPY", 30), self._rebalance)
    # last trading day of each week, 30 minutes before close
    self.schedule.on(self.date_rules.week_end("SPY"), self.time_rules.before_market_close("SPY", 30), self._rebalance)
    # every 30 minutes on days SPY trades
    self.schedule.on(self.date_rules.every_day("SPY"), self.time_rules.every(timedelta(minutes=30)), self._some_action)
    # specific wall-clock time
    self.schedule.on(self.date_rules.every(DayOfWeek.WEDNESDAY), self.time_rules.at(12, 0), self._midday)
    # weekly at 08:00 (from the Getting Started template)
    self.schedule.on(self.date_rules.week_start('SPY'), self.time_rules.at(8, 0), self._rebalance)
```
Docs performance example (one event for the whole universe):
```python
self.schedule.on(self.date_rules.every_day(self._spy), self.time_rules.before_market_close(self._spy, 10), self._rebalance)
```
Note: `time_rules.at(8, 0)` is before the open; a backtest on minute equity data will fire it at the first bar. Prefer `after_market_open` for trading.

URLs: `WA/scheduled-events.md`, `WA/universes/settings.md` (date rule table), `https://raw.githubusercontent.com/QuantConnect/Lean/master/Algorithm.Python/ScheduledEventsAlgorithm.py`

---------------------------------------------------------------------------------------------------

## 5. Warm-up, indicators, consolidators

### Warm-up
- `set_warm_up(100)` feeds 100 bars (per subscription resolution, using each security's trading calendar). `set_warm_up(100, Resolution.DAILY)` feeds 100 daily bars regardless of subscription resolution. `set_warm_up(timedelta(7))` feeds 7 calendar days.
- If you pass a resolution and also registered indicators/consolidators, the warm-up resolution must be less than or equal to the lowest resolution they use.
- `self.is_warming_up` is True during warm-up. You cannot place, update or cancel orders then; LEAN raises "This operation is not allowed in Initialize or during warm up" and the order error `ALGORITHM_WARMING_UP`. Guard with `if self.is_warming_up: return`.
- `on_warmup_finished` fires when warm-up ends.
- Warm-up pumps all subscriptions (and universe selection) so it can be slow and heavy; set a coarse resolution (`self.set_warm_up(timedelta(365), Resolution.DAILY)`).
- Illiquid names, pre-IPO dates, and time outside market hours return fewer points than expected.
- LEAN's own example uses the alias `set_warmup`; both appear in the docs. Use `set_warm_up`.
```python
self.set_warm_up(100)
self.set_warm_up(100, Resolution.DAILY)
self.set_warm_up(timedelta(7))
def on_data(self, data) -> None:
    if self.is_warming_up:
        return
```

### Automatic indicators
- Helper methods on `QCAlgorithm` create the indicator AND wire it to updates. Named after the acronym: `self.sma(...)`, `self.ema(...)`, `self.rsi(...)`, `self.atr(...)`, `self.bb(...)`, `self.std(...)`, `self.roc(...)`, `self.b(...)` (Beta). Check the Supported Indicators page for each helper name; do not guess.
- Indicator resolution must be greater than or equal to the subscription resolution (minute data can feed minute, hour, daily indicators).
- Optional arguments such as moving-average type come before `resolution`, so pass `resolution=` by name.
- `std` is the population standard deviation of its input. On a price series it measures dispersion of price LEVELS, not volatility. For volatility, chain it onto `LogReturn` or `RateOfChange` with `Of` (docs wording).
- Do not call `update` or `register_indicator` on an automatic indicator: it gets double updates.
- Readiness: `indicator.is_ready`; sample count: `indicator.samples`; value: `indicator.current.value`; previous: `indicator.previous`; multi-output indicators expose parts (e.g. `bb.upper_band.current.value`); window of past values: `indicator.window[0]`, size via `indicator.window.size = 10` (default 2).
- Default indicator name looks like `sma(20,SPY_day)`.
- To change the price field use `selector=` e.g. `Field.OPEN`, `Field.HIGH`, `Field.VOLUME`.
- Warm-up options: (a) algorithm warm-up (`set_warm_up`); (b) `self.warm_up_indicator(symbol, indicator, Resolution.DAILY)` (indicator must support a warm-up period); (c) `self.settings.automatic_indicator_warm_up = True` set BEFORE creating indicators (does not fill built-in rolling windows; does not work for all indicators); (d) manual `history` loop. After any history-based warm-up, check `is_ready`, reset and widen the lookback if needed.
- `self.indicator_history(indicator, symbol, period, resolution)` returns historical indicator values (resets the indicator).
- `indicator.reset()`, `self.deregister_indicator(indicator)`.
- If you omit the resolution in a helper, which resolution it uses: **UNVERIFIED** in the pages read. Always pass `Resolution` explicitly.
```python
symbol = self.add_equity("SPY").symbol
self._sma = self.sma(symbol, 20, Resolution.DAILY)
self._atr = self.atr(symbol, 14, resolution=Resolution.DAILY)
self._rsi = self.rsi("SPY", 10, MovingAverageType.SIMPLE, Resolution.DAILY, Field.OPEN)
self._std = self.std(symbol, 22)
self.set_warm_up(20, Resolution.DAILY)

def on_data(self, slice: Slice) -> None:
    if self.is_warming_up or not self._sma.is_ready:
        return
    value = self._sma.current.value
```
Warm-up helper and automatic warm-up (docs):
```python
self._sma = self.sma(self._symbol, 20)
self.warm_up_indicator(self._symbol, self._sma)
self.warm_up_indicator(self._symbol, self._sma, Resolution.DAILY)
# or
self.settings.automatic_indicator_warm_up = True
self._sma = self.sma(symbol, 20, Resolution.DAILY)
```
Two-asset indicator (Beta): `self._beta = self.b(self._aapl, self._spy, 21, Resolution.DAILY)` then `self.warm_up_indicator([self._aapl, self._spy], self._beta, Resolution.DAILY)`.

### Manual indicators and registration
- Construct with the class (PascalCase), e.g. `SimpleMovingAverage(10)`, `ExponentialMovingAverage(14)`, `BollingerBands(20, 2)`, `RelativeStrengthIndex(10, MovingAverageType.SIMPLE)`.
- Either call `indicator.update(time, value)` yourself, or `self.register_indicator(symbol, indicator, consolidator_or_resolution_or_timedelta, selector)`. Never do both.
```python
self._symbol = self.add_equity("SPY", Resolution.MINUTE).symbol
self._indicator = SimpleMovingAverage(10)
self.register_indicator(self._symbol, self._indicator, timedelta(minutes=7))   # 10 x 7-minute bars
self.register_indicator(self._symbol, self._indicator, Resolution.HOUR)
self._rsi = RelativeStrengthIndex(10, MovingAverageType.SIMPLE)
self.register_indicator(self._symbol, self._rsi, Resolution.DAILY, Field.HIGH)
self.deregister_indicator(self._rsi)
```
Dynamic universe: create a manual indicator plus a consolidator you can remove later:
```python
self._ema = ExponentialMovingAverage(14)
self._consolidator = TradeBarConsolidator(1)
self._consolidator.data_consolidated += self._on_data_consolidated
self.subscription_manager.add_consolidator(self._symbol, self._consolidator)

def _on_data_consolidated(self, sender, bar):
    self._ema.update(bar.end_time, bar.close)
```
Indicator update events: `self.auto_bb.updated += self.update_event_handler` with signature `(self, indicator, indicator_data_point)`.

### RollingWindow
`self._close_price_window = RollingWindow[float](4)`; `.add(value)`; `.is_ready` when full; `.size`; index 0 is the newest value, `[window.count-1]` the oldest.

### Consolidators
- Simplest: `self._consolidator = self.consolidate(self._symbol, timedelta(minutes=10), self._consolidation_handler)` with handler `def _consolidation_handler(self, consolidated_bar: TradeBar) -> None`. Also `self.consolidate(symbol, Resolution.DAILY, handler)`.
- Constructors: `TradeBarConsolidator(timedelta(days=1))`, `TradeBarConsolidator(3)` (count based), `TradeBarConsolidator.from_resolution(Resolution.DAILY)`, `QuoteBarConsolidator(...)`, `TickConsolidator`, `TickQuoteBarConsolidator`, `RenkoConsolidator`, `RangeConsolidator`, `MarketHourAwareConsolidator`, `IdentityDataConsolidator[TradeBar]()`.
- Manual wiring: `self._consolidator.data_consolidated += self._handler` (handler `(self, sender, consolidated_bar)`), then `self.subscription_manager.add_consolidator(self._symbol, self._consolidator)`.
- Period must be greater than or equal to the subscription resolution (minute to 10-minute works; hour to 10-minute does not).
- Never write `self._handler()` with parentheses when registering handlers (scheduled events and consolidators).
- Multi-day and hourly bars start from the first data point (time period consolidators) or the top of the hour (US equity 1-hour bars end at 10:00, not 10:30; use `start_time=timedelta(hours=9, minutes=30)` to align to the open). Calendar consolidators end on fixed calendar boundaries.
- Latest bars: `self._consolidator.current`, `self._consolidator.previous`; the in-progress bar is `working_bar` / `working_data`.
- Remove a consolidator when its security leaves a dynamic universe: `self.subscription_manager.remove_consolidator(self._symbol, self._consolidator)`. If you do not, they pile up and kill the algorithm with out-of-memory (docs).
- Only consolidate to a COARSER period than the subscription; a same-resolution consolidator rebuilds bars LEAN already gave you (performance page). If you only need the close, a scheduled event at the end of the period is cheaper.
- Plot consolidated bars with `self.plot("<chart>", "<series>", consolidated_bar)`.
- RAW data: after a split or dividend, reset and re-warm consolidators/indicators with `SCALED_RAW` history (docs code):
```python
def on_data(self, data: Slice):
    if (data.splits.contains_key(self._symbol) and data.splits[self._symbol].type == SplitType.SPLIT_OCCURRED
            or data.dividends.contains_key(self._symbol)):
        if self._consolidator.working_data:
            history = self.history[TradeBar](self._symbol, self._consolidator.working_data.time, self.time,
                                             data_normalization_mode=DataNormalizationMode.SCALED_RAW)
            self._consolidator.reset()
            for bar in history:
                self._consolidator.update(bar)
```
And for an indicator:
```python
if data.splits.contains_key(self._symbol) or data.dividends.contains_key(self._symbol):
    self._sma.reset()
    trade_bars = self.history[TradeBar](self._symbol, self._sma.warm_up_period, Resolution.DAILY,
                                        data_normalization_mode=DataNormalizationMode.SCALED_RAW)
    for trade_bar in trade_bars:
        self._sma.update(trade_bar.end_time, trade_bar.close)
```
(The final `update` loop is the minimal completion of the docs snippet, which is cut off in the fetched text. Treat as lightly adapted.)

Candlestick patterns: `patterns = CandlestickPatterns(self); self.two_crows = patterns.two_crows(self._symbol)`.

URLs: `WA/historical-data/warm-up-periods.md`, `WA/indicators/key-concepts.md`, `WA/indicators/automatic-indicators.md`, `WA/indicators/manual-indicators.md`, `WA/indicators/supported-indicators.md`, `WA/indicators/supported-indicators/standard-deviation.md`, `WA/historical-data/rolling-window.md`, `WA/consolidating-data/getting-started.md`, `WA/consolidating-data/consolidator-types/time-period-consolidators.md`, `WA/consolidating-data/updating-indicators.md`, `https://raw.githubusercontent.com/QuantConnect/Lean/master/Algorithm.Python/WarmupAlgorithm.py`

---------------------------------------------------------------------------------------------------

## 6. History requests, cost, and performance

History API (docs)
```python
history = self.history(symbol, 5, Resolution.DAILY)                      # trailing 5 bars
history = self.history(TradeBar, symbol, 5, Resolution.MINUTE)           # typed
history = self.history(TradeBar, [spy, qqq], 3)                          # default = subscription resolution
history = self.history(TradeBar, symbol, timedelta(3), Resolution.MINUTE)  # trailing calendar days
history = self.history(TradeBar, symbol, datetime(2020, 1, 1), datetime(2021, 1, 1), Resolution.DAILY)
bars = self.history[TradeBar](self._symbols, 30, Resolution.DAILY)       # iterable of bars, no DataFrame
history = self.history(universe, 5, Resolution.DAILY, flatten=True)     # universe history as DataFrame
```
- Output is a pandas DataFrame with a multi-index (symbol, time). Columns: `open, high, low, close, volume` (lower case). `history.loc[symbol]`, `history.unstack(0).close` are used in the docs. Empty result = no data (check `.empty`).
- Integer lookback counts bars in market hours and can cross days; `timedelta` days are calendar days; datetime ranges are in algorithm time zone.
- QC data provider limits: Daily and Hour history all available; Minute 1 year; Second 2 months; Tick 1 month (Common Errors page, trailing data via the QuantConnect provider).
- Failure modes: missing data for illiquid or pre-IPO assets; `indicator_history` returns fewer points than requested if data is short.
- "Algorithm warm-up vs history": warm-up is one line and updates indicators and universes but can feed more data than needed, and is slow with derivatives.

Cost and performance rules (Algorithm Performance page; this is QC's own checklist, in its priority order)
1. Measure first (short backtest, Performance chart; `self.settings.performance_sample_period` can be set; profile Python).
2. Reduce data volume: biggest lever. Runtime is roughly proportional to data points. Minute data for 50 US Equities over a decade is tens of millions of points.
   - Coarsest resolution that answers the question: `self.universe_settings.resolution = Resolution.DAILY` for once-a-day decisions.
   - Warm up at the resolution you need: `self.set_warm_up(timedelta(365), Resolution.DAILY)`.
   - During warm-up a selection function can return `Universe.UNCHANGED` to only accumulate data.
   - Cap universe size with an explicit limit (`[:50]`). Each subscription is about 5 MB RAM.
   - Remove subscriptions you finished with (`remove_security`), leave extended hours off unless needed, drop unused secondary resolutions.
3. Keep history requests out of repeated paths. Never call `history` in `on_data`, in a loop over universe securities, or inside a universe selection function. A bulk history in `initialize` can exhaust memory. Preference order for warm-up data: indicators with warm-up periods (`self.settings.automatic_indicator_warm_up = True`), indicator extensions, `Security.session`, then a `RollingWindow`. If you must call history, batch all symbols into one call, request only the fields you need, iterate typed bars (`self.history[TradeBar](...)`) to skip DataFrame cost, cache the result in a member variable, and save derived data to the Object Store.
4. Thin event handlers: put periodic work in scheduled events; one scheduled event per market, not per security; read greeks/cached values rather than recomputing; batch orders; do not submit orders that will be rejected (check before: `quantity = self.calculate_order_quantity(symbol, weight); if quantity != 0: self.market_order(symbol, quantity)`); filter ticks at source; train ML models outside the time step (a time step normally has 10 minutes).
5. Cache objects: keep the `Security` returned by `add_equity` (`self._equity = self.add_equity("AAPL")`), read repeated values into locals, track open tickets yourself instead of calling `self.transactions.get_open_orders()` in hot loops.
6. Use built-in indicators (C#) over pure-Python loops; vectorize with NumPy.
7. Node size is last. A single backtest cannot be split across nodes; extra cores do not speed up your strategy logic.

Asynchronous universe selection (`self.universe_settings.asynchronous = True`) speeds selection. If you enable it: no history requests in the filter function; do not read `portfolio`, `securities` or `transactions` there; do not modify from elsewhere any class variable the filter also changes.
```python
self.universe_settings.asynchronous = True
self.add_universe(self.universe.top(50))
```
Memory: LEAN stops algorithms whose RAM average exceeds the node limit; free node details are in section 10.

URLs: `WA/historical-data/getting-started.md`, `WA/historical-data/history-requests.md`, `WA/historical-data/history-responses.md`, `WA/historical-data/common-errors.md`, `WA/key-concepts/algorithm-performance.md`, `WA/universes/settings.md#09-Asynchronous-Selection` (page `WA/universes/settings.md`)

---------------------------------------------------------------------------------------------------

## 7. Orders

Order methods (all return an `OrderTicket` unless stated)
```python
self.market_order(symbol, quantity, tag="x", order_properties=props)   # also self.buy(...), self.sell(...), self.order(...)
self.limit_order(symbol, quantity, limit_price, tag=..., order_properties=...)
self.market_on_open_order(symbol, quantity, tag=..., order_properties=...)
self.market_on_close_order(symbol, quantity, tag=..., order_properties=...)
self.set_holdings("IBM", 0.5)                                          # portfolio weight, via market orders
self.set_holdings("IBM", 0.5, liquidate_existing_holdings=True)
self.set_holdings([PortfolioTarget("SPY", 0.8), PortfolioTarget("IBM", 0.2)], liquidate_existing_holdings=True)
self.liquidate()                                                       # all positions; returns tickets
self.liquidate("IBM", tag="Liquidated")
quantity = self.calculate_order_quantity("IBM", 0.4)                   # fee-adjusted shares for a weight
self.stop_market_order(symbol, -quantity, stop_price, tag="stop loss")
```
Rules
- Short quantity = negative. `quantity` is in shares/units, `set_holdings` weight is a fraction of portfolio value (0.5 = 50%). The weight is an unleveraged value (docs: 2x leverage with weight 1.0 uses half the buying power).
- `set_holdings` places NO order and logs nothing if the result rounds to zero or is under `minimum_order_margin_portfolio_percentage`. It keeps a 0.25% cash buffer (`free_portfolio_value_percentage`); widen with `self.settings.free_portfolio_value_percentage = 0.05` if orders are rejected for buying power.
- Passing a list of `PortfolioTarget` to `set_holdings` sells before buying (reduces positions first). With `liquidate_existing_holdings=True` the targets define the whole portfolio.
- `liquidate` cancels pending orders for the symbol, sends market orders, works for all asset classes except Crypto. Disable globally with `self.settings.liquidate_enabled = False`.
- Market orders are synchronous in backtests and, by default, fill immediately; if not filled within 5 seconds the algorithm continues (`self.transactions.market_order_fill_timeout`). Use `asynchronous=True` for large batches; the `asynchronous` argument comes before `tag`, so pass `tag=` by name or the call fails.
- Order pre-checks (pre-trade risk control): security tradable and in the universe; market open (market orders converted to MOO if possible); last known price not zero; quantity not zero and not below the lot size; enough buying power.
- Fills in backtests: the fill model decides at each time step (resolution of your data sets the fill frequency).
  - Equity market order: fills completely and immediately at the best-effort ask (buy) or bid (sell) from the most recent `QuoteBar`/quote tick, plus/minus slippage. Only during regular trading hours.
  - Limit order (equity): the model needs a trade bar whose `end_time` is later than the order time, so it waits for the NEXT bar. Buy fills if bar `low < limit` at `min(open, limit)`; sell if `high > limit` at `max(open, limit)`. No fills on stale data or with data timestamped at the order time (anti look-ahead).
  - Stop market (equity): waits for the next bar; buy when `high >= stop` at `max(open, stop)` + slippage; sell when `low <= stop` at `min(open, stop)` - slippage.
  - Backtests assume complete fills (no partial fills unless you write a custom fill model).
  - Stale fills: if price data is an hour or more old (setting `stale_price_time_span`), a market order waits (hour/daily and mostly second/minute subscriptions) or fills with a warning (tick). Waiting orders stay `OrderStatus.SUBMITTED`. Only market orders can fill on stale data.
- **Daily-bar strategies**: the daily bar is delivered at 4:00 PM ET when the market is already closed, so a market order placed in that `on_data` is converted to a market-on-open order and fills at the next session open (order-errors FAQ). To avoid the conversion, order while the market is open (`if self.is_market_open(self._symbol): ...`). This is how "signal today, fill next open" works in LEAN backtests.
- Market on open (MOO): fills at the official opening auction; submit at least 2 minutes before the open. Not allowed during regular hours (error `MARKET_ON_OPEN_NOT_ALLOWED_DURING_REGULAR_HOURS`). Not supported for markets that run 24/7. Backtest fill price: `TradeBar` buy/sell at open +/- slippage; `QuoteBar` at best-effort ask/bid. If the price gaps and you can no longer afford the quantity, the order is rejected: keep a buying-power buffer.
- Market on close (MOC): fills at the official closing auction. Default requirement: place it at least 15.5 minutes before the close (`MarketOnCloseOrder.submission_time_buffer = timedelta(minutes=10)` changes the buffer; otherwise order error `MARKET_ON_CLOSE_ORDER_TOO_LATE`).
- Limit prices and stop prices are rounded to the security's `minimum_price_variation`.
- `time_in_force`: `TimeInForce.GOOD_TIL_CANCELED` (default), `TimeInForce.DAY`, `time_in_force.good_til_date(datetime)`. Set `self.default_order_properties.time_in_force = TimeInForce.DAY` or pass `order_properties`.
- Update limit orders via ticket: 
  ```python
  ticket = self.limit_order("SPY", 100, 221.05, tag="original tag")
  update_settings = UpdateOrderFields()
  update_settings.quantity = 80
  update_settings.limit_price = 222.00
  response = ticket.update(update_settings)
  if response.is_success: ...
  ```
- Cancel: `response = ticket.cancel("reason")`; `response.is_success`.
- Tickets: `ticket.status`, `ticket.quantity_filled`, `ticket.average_fill_price`, `ticket.time` (UTC), `OrderStatus.FILLED / PARTIALLY_FILLED / SUBMITTED / CANCELED / INVALID`.
- Open orders are cancelled/set `INVALID` automatically when a fill leaves too little margin for them.
- Split adjustment of open orders is automatic.
- Combo orders (verified for Options; "currently only work for trading Option contracts" for combo market and "Option contracts and their underlying Equities" for combo limit): `Leg.create(contract.symbol, quantity)`, at least one positive and one negative leg, each leg a unique contract, `self.combo_market_order(legs, 1)`, `self.combo_limit_order(legs, 1, limit_price)` (single net limit price for all legs; do not set per-leg prices), `combo_leg_limit_order` also exists. The quantity argument is a global multiplier and sets the direction for fill modelling. Leave details to the options reference.
- Useful state: `self.portfolio.invested`, `self.portfolio[symbol].invested`, `.is_long`, `.is_short`, `self.securities[symbol].price`, `self.is_market_open(symbol)`.

Common order errors (OrderResponseErrorCode names in the docs): `SECURITY_PRICE_ZERO` (-16) and `SECURITY_HAS_NO_DATA` (-19): ordering in the same step you subscribe; fix with `seed_initial_prices`. `EXCEEDED_MAXIMUM_ORDERS` (-20): per-backtest order quota (Free 10K orders, Quant Researcher 10M). `ALGORITHM_WARMING_UP` (-24). `ORDER_QUANTITY_LESS_THAN_LOT_SIZE`. `EXCHANGE_NOT_OPEN`. `INSUFFICIENT_BUYING_POWER`.

URLs: `WA/trading-and-orders/key-concepts.md`, `WA/trading-and-orders/order-types/market-orders.md`, `WA/trading-and-orders/order-types/limit-orders.md`, `WA/trading-and-orders/order-types/market-on-open-orders.md`, `WA/trading-and-orders/order-types/market-on-close-orders.md`, `WA/trading-and-orders/order-types/combo-market-orders.md`, `WA/trading-and-orders/order-types/combo-limit-orders.md`, `WA/trading-and-orders/position-sizing.md`, `WA/trading-and-orders/liquidating-positions.md`, `WA/trading-and-orders/order-management/order-tickets.md`, `WA/trading-and-orders/order-properties.md`, `WA/trading-and-orders/pre-trade-risk-control.md`, `WA/trading-and-orders/order-errors.md`, `WA/reality-modeling/trade-fills/supported-models/equity-model.md`, `WA/reality-modeling/trade-fills/key-concepts.md`

---------------------------------------------------------------------------------------------------

## 8. Reality modeling

Defaults and structure
- Default brokerage model is `DefaultBrokerageModel` (all order types and asset classes allowed, margin account). It uses the `EquityFillModel` for equities, `NullSlippageModel` (zero slippage), and, for fees, the `InteractiveBrokersFeeModel` for equities (and zero fees for Forex, CFD, Crypto).
- Reality models are per security (fill, slippage, fee, buying power, settlement, short availability, margin interest rate...) or per portfolio (margin call model). The defaults "assume you trade highly liquid assets"; for illiquid names or large size write custom models.
- `set_brokerage_model(BrokerageName..., AccountType...)` sets default models for each security (fees, order validity, leverage, settlement, supported order types). Docs say a brokerage model overrides security-level models you set manually, so call it first and apply overrides after. In live trading it is not ignored: it blocks invalid orders before they reach the broker.

Interactive Brokers
```python
self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.CASH)
self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_FIX, AccountType.MARGIN)
```
- IB model models: `EquityFillModel` for equities, `NullSlippageModel`, `InteractiveBrokersFeeModel`, margin accounts get 2x leverage for equities (50x forex, 10x CFD, 1x others), `ImmediateSettlementModel` (except cash accounts: US Equities and Equity Options use `DelayedSettlementModel`, T+1 at 6 AM ET), `NullMarginInterestRateModel`, default market USA for equities. No fractional trading.
- IB fee for US Equities: $0.005 per share, $1 minimum, maximum 1% of trade value (if the maximum is below the minimum, the maximum is charged).
- IB supports Market, Limit, Limit if touched, Stop market, Stop limit, Trailing stop, MOO, MOC for US Equity (table on the IB page); combo orders are options only.

Fill models
- `security.set_fill_model(ImmediateFillModel())`; `EquityFillModel` is the equity default. Equity fills use quotes: buys at the ask, sells at the bid, so you pay the spread. If you filter out quote ticks you remove what the equity market-order model uses.
- Custom: subclass `FillModel` and override e.g. `market_fill(self, asset, order)` returning an `OrderEvent`; set `security.set_fill_model(MyFillModel())`. Used for partial fills.

Slippage models
```python
security.set_slippage_model(NullSlippageModel.INSTANCE)
security.set_slippage_model(ConstantSlippageModel(0.01))          # 1% of price, value in (0, 1)
security.set_slippage_model(VolumeShareSlippageModel())           # volume_limit=0.025, price_impact=0.1; needs bar volume
security.set_slippage_model(MarketImpactSlippageModel(...))       # exists; constructor args not read, see page
```
Fee models
```python
security.set_fee_model(ConstantFeeModel(0))                       # also ConstantFeeModel(0, "USD")
security.set_fee_model(InteractiveBrokersFeeModel())
```
Live trading: fee model still sizes orders, but the cash book uses the brokerage's actual fee.

Buying power and margin
```python
security.set_buying_power_model(BuyingPowerModel(3))              # 3x leverage on this security
self.portfolio.set_margin_call_model(DefaultMarginCallModel(self.portfolio, self.default_order_properties))
```
- Margin call warning at 5% remaining; `DefaultMarginCallModel` margin buffer default 10%. Margin handlers: `on_margin_call_warning`, `on_margin_call(self, requests)`.
- Settlement: `security.set_settlement_model(DelayedSettlementModel(7, timedelta(hours=8)))` or `ImmediateSettlementModel()`. Cash-settlement pitfall: in a CASH account, US Equity sale proceeds are unsettled until T+1 6 AM ET (default rules), so you cannot reuse the cash immediately; margin accounts do not have that delay.

Security initializer (per-security setup, essential with universes)
```python
# overwrite the default initializer
self.set_security_initializer(self._custom_security_initializer)
def _custom_security_initializer(self, security: Security) -> None:
    security.set_fee_model(ConstantFeeModel(0, "USD"))

# one-liner
self.set_security_initializer(lambda security: security.set_fee_model(ConstantFeeModel(0, "USD")))

# extend the default one instead of replacing it (call BEFORE subscriptions)
self.add_security_initializer(self._custom_security_initializer)
```
- `set_security_initializer` REPLACES the default initializer, which applies the brokerage model's fill, slippage, fee, buying power, settlement, short availability and margin interest models, sets leverage, and attaches a seeder. Prefer `add_security_initializer`, placed before `add_equity`/`add_universe`.
- A second initialization path appears in the settlement page: `self.set_security_initializer(CustomSecurityInitializer(self.brokerage_model, SecuritySeeder.NULL))` (a custom subclass of `BrokerageModelSecurityInitializer`; see that page).

Seeding prices
- A freshly added security has price 0 until its first bar. Ordering or sizing then fails with `SECURITY_PRICE_ZERO` / `SECURITY_HAS_NO_DATA`.
- Fix: `self.settings.seed_initial_prices = True` in `initialize` (seeds all selected and manually added securities with their last known price). QC puts it in its starter template together with `automatic_indicator_warm_up`.
- The Initialization page says the default security initializer "initializes each security with a seeder function" while `seed_initial_prices` defaults to False; how the two interact is **UNVERIFIED**. Set the flag explicitly.

URLs: `WA/reality-modeling/key-concepts.md`, `WA/reality-modeling/brokerages/key-concepts.md`, `WA/reality-modeling/brokerages/supported-models/interactive-brokers.md`, `WA/reality-modeling/transaction-fees/key-concepts.md`, `WA/reality-modeling/transaction-fees/supported-models.md`, `WA/reality-modeling/slippage/key-concepts.md`, `WA/reality-modeling/slippage/supported-models.md`, `WA/reality-modeling/trade-fills/key-concepts.md`, `WA/reality-modeling/trade-fills/supported-models/equity-model.md`, `WA/reality-modeling/buying-power.md`, `WA/reality-modeling/margin-calls.md`, `WA/reality-modeling/settlement/key-concepts.md`, `WA/initialization.md#07-Set-Security-Initializer`, `WA/universes/settings.md`

---------------------------------------------------------------------------------------------------

## 9. Charting, logging, runtime statistics, Object Store

Charting
```python
chart = Chart("<chartName>")
self.add_chart(chart)
chart.add_series(Series("EMA", SeriesType.LINE, "$", Color.ORANGE))
self.plot("<chartName>", "<seriesName>", value)                    # auto-creates chart and series
self.plot("<chartName>", sma_short, sma_long)                     # up to 4 indicators, current values
self.plot_indicator("<chartName>", sma_short, sma_long)           # in initialize; plots each update
self.plot("<chartName>", "<series>", trade_bar)                   # candlestick from a TradeBar
```
- `SeriesType`: `LINE` (default), `SCATTER`, `CANDLE`, `BAR`, `STACKED_AREA`, `TREEMAP`. `Series(name, type, index, unit)`; `index` is the sub-chart panel.
- Reserved chart names: Assets Sales Volume, Exposure, Portfolio Margin. Reserved series names exist on default charts (Strategy Equity: Equity, Return; Drawdown: Equity Drawdown; Benchmark; Capacity; Portfolio Turnover).
- Plot quotas per tier (series, points per series): Free 10 / 4,000; Quant Researcher 10 / 8,000; Team 25 / 16,000; Trading Firm 25 / 32,000; Institution 100 / 96,000. Exceeding the series quota STOPS the algorithm ("Exceeded maximum chart series count"); exceeding points drops data. Plot sparsely (e.g. once a day), not every minute.

Logging
```python
self.log("My log message")          # preferred for routine records
self.debug("My debug message")      # orange; max 200 chars; rate-limited; identical consecutive backtest duplicates ignored
self.error("My error message")      # red
self.quit("My quit message")        # stops; `return` after it to exit the method immediately
```
- Log quotas (Resources page): per backtest / per day. Free 10 KB / 3 MB; Quant Researcher 100 KB / 3 MB; Team 1 MB / 10 MB; Trading Firm 5 MB / 50 MB; Institution unlimited. A log line holds at most 8,192 characters (silent truncation). Reading logs counts against the daily quota; quotas refill on a 24-hour rolling window.
- Live: a project's log keeps up to 1,000,000 lines for two years (Resources page). The Logging page still says 100,000 lines for one year. The two QC pages disagree; treat as UNVERIFIED which is current.
- Never log without bound in `on_data` or high-frequency scheduled events. Log changes, not every pass. Put trade context in the order `tag=` instead. Do not log dataset content (not permitted).
- Gate verbose logs behind a level check (docs pattern: `if self._log_level >= 2: self._trace(2, f"...")`).
- Put final state in `on_end_of_algorithm`.

Runtime statistics (banner on the results page)
```python
self.set_runtime_statistic(name, value)          # value: str or number
value = self.runtime_statistics[name]            # dict of strings
```
Do not try to set a default runtime statistic (Equity, Fees, Holdings, Net Profit, PSR, Return, Unrealized, Volume): LEAN overwrites it.

Object Store (save results/state between runs; paid organizations only on QC Cloud)
```python
save_successful = self.object_store.save(f"{self.project_id}/string_key", string_sample)
save_successful = self.object_store.save_bytes(f"{self.project_id}/bytes_key", bytes_sample)
if self.object_store.contains_key(key):
    data = self.object_store.read(key)          # also read_bytes
    self.object_store.delete(key)               # raises if the key does not exist
file_path = self.object_store.get_file_path("df_to_csv")
df.to_csv(file_path)
max_size = self.object_store.max_size
```
- Free organizations cannot write: the algorithm logs "The current user does not have permission to write to the organization Object Store". Paid organizations get 50 MB free.
- Prefix keys with the project ID to avoid overwriting other projects' keys. Save once in `on_end_of_algorithm` to avoid slowing a backtest. Live access is slower; keep objects under 50 MB. The store caches reads; call `clear` to drop the cache if two projects share a key. A downloaded file is only for Institution tier.
- Docs example for logging orders to a text file in the Object Store (header row `Time,Symbol,Price,Quantity,Tag\n`) exists on the Object Store page.

URLs: `WA/charting.md`, `WA/logging.md`, `WA/statistics/runtime-statistics.md`, `WA/object-store.md`, `https://www.quantconnect.com/docs/v2/cloud-platform/organizations/resources.md` (Log Quotas), `https://www.quantconnect.com/docs/v2/cloud-platform/object-store.md`, `https://www.quantconnect.com/docs/v2/cloud-platform/backtesting/results.md`

---------------------------------------------------------------------------------------------------

## 10. Pitfalls and best practices QuantConnect documents

Correctness
- Look-ahead: LEAN delivers bars at `end_time` and you cannot pass the time frontier, which reduces look-ahead risk. You still introduce it by choosing a universe of assets that did well in the backtest, by initializing indicators with winners, by using financial statement data at period end instead of release date, and by using adjusted prices to test price-level factors. Use dynamic universes and point-in-time data (research guide).
- Survivorship bias: do not backtest only today's index members; use a dynamic universe or constituent universe.
- Warm-up: indicators are not valid before `is_ready`; orders during warm-up are rejected (`is_warming_up` guard). Warm up indicators with `set_warm_up`, `warm_up_indicator` or `automatic_indicator_warm_up`, then check `is_ready`. Check history length (illiquid assets return fewer points).
- "Data not ready": check the `Slice` for the symbol before indexing (`slice.bars.get(symbol)`), even with fill-forward; a security added in the current step may have no data and price 0. Seed prices.
- Use the right bar type: `slice.bars` for `TradeBar`, `slice.quote_bars` for `QuoteBar`.
- Time zone: do not mix naive `self.time` and aware `self.utc_time`.
- Raw data: reset indicators/consolidators on splits and dividends and re-warm with `SCALED_RAW`.
- `std` on price is not volatility.
- Callback registration without parentheses (`self._f` not `self._f()`).
- `tag=` must be passed by name when `asynchronous` precedes it.
- Daily data with intraday scheduled orders gives stale fills. Orders at the very open of illiquid stocks do the same.
- Market orders when the market is closed turn into MOO orders (fill at next open).
- Cash accounts: equity sale proceeds settle T+1; margin accounts are the default for the default brokerage model.
- Do not subscribe and trade a symbol in the same step without seeding.
- Do not read indicator values for a security that has left the universe; clean up consolidators/indicators in `on_securities_changed`.
- Keep order handlers free of order placement (infinite loop risk).
- The backtest fill price for market orders is the best-effort bid/ask at the current bar's end, not that bar's close: expect fills at current prices at the end time of the bar that triggered your decision, with spread and slippage added. Limit and stop orders wait for the next bar.

Free tier (Cloud, per the Resources, Tier Features, Order Errors, Charting, Object Store pages)
- Logs: 10 KB per backtest, 3 MB per day.
- Orders: 10,000 per backtest (Quant Researcher 10 million).
- Chart: 10 series, 4,000 points per series.
- Data: free tier covers minute to daily resolution; second and tick data are listed as a Quant Researcher feature (the page lists them there, which implies Free has none: stated by implication only).
- Object Store: not writable on Free.
- Compute: one free `B-MICRO` backtest node with a 20-second launch delay and a cap of 200 backtests per day; one coding session at a time. Typical RAM about 5 MB per subscription. An `on_data` or scheduled callback must return within 10 minutes. Backtest nodes: B-MICRO 2 cores, 8 GB RAM.
- Backtests may be forced to end a set number of months before today if the organization manager enables an out-of-sample period (Initialization page).

Recommended skeleton for a typical student algorithm (assembled only from documented calls)
```python
from AlgorithmImports import *

class StudentAlgorithm(QCAlgorithm):

    def initialize(self) -> None:
        self.set_start_date(2020, 1, 1)
        self.set_end_date(2021, 1, 1)
        self.set_cash(100000)
        self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
        self.settings.seed_initial_prices = True
        self.settings.automatic_indicator_warm_up = True

        self._symbol = self.add_equity("SPY", Resolution.DAILY).symbol
        self.set_benchmark(self._symbol)
        self._sma = self.sma(self._symbol, 50, Resolution.DAILY)
        self.set_warm_up(50, Resolution.DAILY)

        self.schedule.on(
            self.date_rules.week_start(self._symbol),
            self.time_rules.after_market_open(self._symbol, 30),
            self._rebalance)

    def _rebalance(self) -> None:
        if self.is_warming_up or not self._sma.is_ready:
            return
        price = self.securities[self._symbol].price
        if price > self._sma.current.value:
            self.set_holdings(self._symbol, 1, tag="above SMA")
        else:
            self.liquidate(self._symbol, tag="below SMA")

    def on_order_event(self, order_event: OrderEvent) -> None:
        if order_event.status == OrderStatus.FILLED:
            self.log(f"{self.time}: {order_event}")
```
This skeleton was assembled from documented pieces but never run by the author of this file. It has not been executed in a backtest: treat it as written and reviewed against the docs, not validated.

---------------------------------------------------------------------------------------------------

## 11. Errors and inconsistencies found in the QC docs (do not copy these literally)

- Event Handlers page: `def on_margin_call(self, requests): -> List[SubmitOrderRequest]:` is invalid Python (stray colon). Correct form: `def on_margin_call(self, requests: List[SubmitOrderRequest]) -> List[SubmitOrderRequest]:`.
- Universe Settings page, Asynchronous Selection example: uses `//` as a comment marker (invalid in Python). Use `#`.
- Liquidating Positions page: `// Liquidate your entire portfolio` followed by `self.liquidate()`; the comment marker is invalid in Python.
- Combo Market Orders page: `ticket = self.combo_market_order(legs, 1)` then loops `for ticket in tickets`; the variable name is inconsistent (`tickets`). Use one name.
- Securities Requesting Data page: subscribes `VIX` with `add_equity`; VIX is an index (use the index API; not covered here).
- Liquidity universe page intro mentions `universe.dollar_volume.top`, but all examples use `self.universe.top(n)`. Use `self.universe.top(n)`.
- Warm-up: pages use `set_warm_up` and `set_warmup` (LEAN examples too). Both resolve; prefer `set_warm_up`.
- Date rule `every`: the table shows `every(days: list[DayOfWeek])`, LEAN's example uses `every(DayOfWeek.MONDAY, DayOfWeek.FRIDAY)`. Both are shown in the docs; the single-day form `every(DayOfWeek.WEDNESDAY)` is in the LEAN example.
- Equity fill model page: for TradeBar-only subscriptions, "best effort" fallback text says "closing bid price of the most recent QuoteBar", which is likely a copy error. Do not quote it.
- Live log retention: Logging page (100,000 lines, 1 year) vs Resources page (1,000,000 lines, 2 years).
- Docs say `set_brokerage_model` "overrides any security level models you manually set" and elsewhere that you can override models per security. Order of calls matters; set the brokerage model first.

## 12. Items searched and NOT verified (do not state as fact)
- Default resolution of automatic indicator helpers when `resolution` is omitted: **UNVERIFIED**.
- Exact timing of equity market-order fill relative to the NEXT bar for minute subscriptions: the docs say market orders fill immediately at the best-effort bid/ask of the latest quote data (so within the current time step), while limit and stop orders wait for the next bar. Any statement that "all orders fill at the next bar's open" is not supported by the docs. Daily-bar market orders sent at the close become MOO and fill at the next open (verified, order errors FAQ).
- Whether any "bar start vs end" convention differs for custom data: **UNVERIFIED** (not read).
- Hard numbers for second/tick availability on the Free tier: **UNVERIFIED** beyond the implication above.
- `MarketImpactSlippageModel` constructor arguments: **UNVERIFIED** (not read).
- `Security.session`, `security_data_filter` (`set_data_filter`) and Framework (alpha/portfolio/risk/execution models) were not covered.
- Live-trading behavior in general: out of scope; only differences cited above are verified.

---

# Part 2. Options


Purpose: a verified reference for writing LEAN Python code for SPY equity options and SPX/SPXW index options (0DTE straddles, GEX).
Source rule: every API name below was read in the official docs (https://www.quantconnect.com/docs/v2/...) or in the LEAN source/examples on GitHub (QuantConnect/Lean, master), fetched on 2026-12-15.
Style: current PEP8 snake_case API only (`add_option`, `set_filter`, `on_data`, `option_chains`).
Labels: `[DOC]` = stated in the official docs. `[SRC]` = read in LEAN GitHub source or example, not stated in the docs. `UNVERIFIED` = not found in either; do not give the student code that depends on it without testing it.

Golden rules for the tutor:
1. Never invent an API. If it is not in this file or the linked page, say "not verified" and ask to check the docs.
2. Use the canonical Option symbol (`option.symbol`) only to read chains and to build `OptionStrategies`. Trade only contract symbols (`contract.symbol`).
3. Underlying equity data must be RAW (strikes are raw prices).
4. Narrow every filter. Option subscriptions are the main cost driver.

Base URL for the docs below: `https://www.quantconnect.com/docs/v2/writing-algorithms/` (abbreviated `WA/`). Append `.md` for the markdown version.

---

## 1. Subscribing to options

### 1.1 Equity options (SPY)
Rules [DOC]
- `add_option(ticker)` creates a universe of option contracts for the underlying equity and returns an `Option` object. Its `.symbol` is the canonical option symbol. You cannot trade the canonical symbol.
- Call it in `initialize`. Save `option.symbol`.
- If you do not subscribe to the underlying, LEAN adds it automatically with `DataNormalizationMode.RAW`, leverage 0, and fill-forward and extended-hours settings copied from the option. If you already hold a non-RAW underlying subscription, LEAN switches it to RAW.
- If you add the equity yourself, pass `data_normalization_mode=DataNormalizationMode.RAW`. The docs say RAW is required so strike and underlying price are comparable.
- `add_option` arguments: `ticker`, `resolution`, `market`, `fill_forward`, `leverage`, `extended_market_hours`. Anything not set comes from `self.universe_settings`.
- Equity options are American style.

```python
class BasicOptionAlgorithm(QCAlgorithm):
    def initialize(self):
        self.universe_settings.asynchronous = True
        option = self.add_option("SPY")
        option.set_filter(self._filter)
        self._symbol = option.symbol

    def _filter(self, universe):
        return universe.expiration(0, 7).delta(0.35, 0.75)

    def on_data(self, data):
        chain = data.option_chains.get(self._symbol)
        if chain:
            contract = sorted(chain, key=lambda x: (x.expiry, x.greeks.delta))[0]
```
URL: WA/universes/equity-options.md (section "Create Universes")

Explicit RAW underlying (from docs):
```python
self.settings.seed_initial_prices = True
self.underlying = self.add_equity("SPY", data_normalization_mode=DataNormalizationMode.RAW)
option = self.add_option(self.underlying.symbol)
```
URL: WA/securities/asset-classes/equity-options/requesting-data/universes.md (Example 3)

### 1.2 Index options (SPX, SPXW)
Rules [DOC]
- SPX and SPXW are cash-settled, European-style index options.
- `add_index_option("SPX")` gives the standard SPX contracts (monthlies).
- `add_index_option("SPX", "SPXW")` gives the SPXW weeklies/dailies. The second argument is the target option ticker. (Also valid: `add_index_option(index_symbol, "SPXW")` where `index_symbol = self.add_index("SPX").symbol`.)
- The supported-assets table says SPXW is a weekly contract that is tradable on expiry day. SPX standard contracts are not tradable on expiry day. So 0DTE trading needs SPXW.
- If you do not subscribe to the underlying index, LEAN subscribes automatically and sets its fill-forward to match the option.
- `add_index_option` arguments (standard): `ticker`, `resolution`, `market`, `fill_forward`. Non-standard: `underlying` (Symbol), `target_option` (str), `resolution`, `market`, `fill_forward`.
- `add_index(ticker, resolution=Resolution.MINUTE)` returns an `Index`. Index data cannot be traded (`SPX` itself is not tradable; GitHub example asserts "Index is not tradable").
- Data normalization does not matter for indices or index options ("it won't change the outcome").

```python
# Target ticker SPXW, daily 0DTE universe (docs example)
class ZeroDTEIndexOptionUniverseAlgorithm(QCAlgorithm):
    def initialize(self):
        self.set_start_date(2024, 9, 1)
        self.set_end_date(2024, 12, 31)
        index = self.add_index('SPX')
        index_option = self.add_index_option(index.symbol, 'SPXW')
        index_option.set_filter(lambda u: u.expiration(0, 0).strikes(-3, 3))
```
URL: WA/universes/index-options.md (Example 1: 0DTE Contracts)

```python
# Short form shown in several docs examples
option = self.add_index_option("SPX", "SPXW")
self._symbol = option.symbol          # canonical SPXW symbol
```
URL: WA/securities/asset-classes/index-options/handling-data.md (Examples 1-3)

Supported-assets table (SPX family), dataset page [DOC]:
| Underlying | Target ticker | Standard | Weekly | Tradable on expiry day |
|---|---|---|---|---|
| SPX | (none) | yes | no | no |
| SPX | SPXW | no | yes | yes |
URL: WA/datasets/quantconnect/us-index-option-universe.md (section "Supported Assets")

History of SPXW [DOC]: before 2021, SPX standard contracts had limited expiries and SPXW did not have 0DTE every day. SPXW expires five days a week from May 2022 (source linked from the dataset page). Data start: January 2012. So a 0DTE backtest should start in mid-2022 or later for a daily 0DTE series. (The "mid-2022" inference comes from the linked Cboe/S&P article; verify the exact date before using it in a lesson.)

### 1.3 Resolution rules [DOC]
- Option contract data: MINUTE, HOUR, DAILY (TradeBar and QuoteBar). SECOND only in live trading. TICK not supported. Default is MINUTE. Minute is the finest historical option data.
- Underlying resolution must be less than or equal to option resolution. If the underlying is minute, the option must be minute, hour or daily. Do not give the option a finer resolution than the underlying.
- Index (`add_index`): MINUTE, HOUR, DAILY; SECOND only for SPX, NDX, VIX.
- Second-resolution option data is not available in `history` or warm-up. Pattern for live vs backtest:

```python
resolution = Resolution.SECOND if self.live_mode else Resolution.MINUTE
self.add_index_option_contract(self._contract_symbol, resolution)
```
URLs: WA/securities/asset-classes/index-options/requesting-data/individual-contracts.md#03-Resolutions ; WA/securities/asset-classes/index/requesting-data.md

### 1.4 Individual contracts
Rules [DOC]
- Equity: `add_option_contract(symbol)`. Index: the docs use `add_index_option_contract(symbol)` and, in other examples on the same pages, `add_option_contract(symbol)`. Both appear in the docs for index options; prefer `add_index_option_contract` for index contracts (matches the page text).
- Add the contract in one slice, trade in the next. To trade in the same time step, set `self.settings.seed_initial_prices = True` in `initialize`.
- Get contract symbols from `self.option_chain(...)` (preferred) or build them:

```python
self._contract_symbol = SymbolRepresentation.parse_option_ticker_osi(
    'SPXW 240903C05650000', SecurityType.INDEX_OPTION, OptionStyle.EUROPEAN, Market.USA)

# SPXW weekly manually
Symbol.create_option(self._underlying, "SPXW", Market.USA,
    OptionStyle.EUROPEAN, OptionRight.CALL, 3650, datetime(2022, 6, 17))
```
- `remove_option_contract(symbol)` cancels open orders and liquidates the position.
- Options are already leveraged. You cannot change option leverage.
- Subscribing to an equity option contract: if a corporate action happens on the underlying while you hold it, LEAN closes the position automatically.
URLs: WA/securities/asset-classes/index-options/requesting-data/individual-contracts.md ; WA/securities/asset-classes/equity-options/requesting-data/individual-contracts.md

### 1.5 Set the algorithm time zone
Rules [DOC]
- Default algorithm time zone is Eastern Time. `self.time` is in algorithm time zone. Data `end_time` is in exchange time zone (SPX and SPXW exchange zone is America/Chicago [SRC, see section 8]).
- Change with `self.set_time_zone("America/New_York")`.
- `self.time_rules.at(hour, minute, second=0)` fires in the algorithm time zone. Pass a fourth argument to force a zone.
URLs: WA/key-concepts/time-modeling/time-zones.md ; WA/scheduled-events.md

---

## 2. Universe filters (`set_filter`)

### 2.1 How filters work [DOC]
- `option.set_filter(lambda u: ...)` receives an `OptionFilterUniverse` and returns one. Methods chain.
- The filter usually runs at the first bar of each day. New contracts it selects arrive in the next `Slice`. ("Selection Frequency: by default, Index Option universes run at the first time step of each day.")
- Default if you set no filter: standard and weekly contracts, within 1 strike of the underlying price, expiring within 35 days.
- Strike arguments are strike levels (steps in the list of listed strikes), not dollars. `strikes(-10, 10)` = 10 listed strikes below to 10 above the underlying price. [DOC example: "if the underlying price is $302 and strikes are every $5, min -1 and max 1 select 300 and 305"].
- `expiration(min_days, max_days)` is days from today, so `expiration(0, 0)` is same-day expiry and `expiration(0, 7)` is the next 7 days.
- Some filter methods only set an internal flag and do not reduce the contract list immediately.
URL: WA/securities/asset-classes/equity-options/requesting-data/universes.md (sections "Filter by Other Contract Properties", "Default Filter")

### 2.2 Contract property filters [DOC]
Call on the `OptionFilterUniverse` (and also on an `OptionChain`, see section 3):
```
strikes(min_strike: int, max_strike: int)
strikes(strikes: list[float])
strikes_above(price), strikes_below(price)
out_of_the_money() / otm(), in_the_money() / itm()
at_the_money(max_strike_distance=None) / atm(max_strike_distance=None)
calls_only(), puts_only()
standards_only(), weeklys_only()
front_month(), back_months(), back_month(), farthest_expiration()
expiration(min_expiry_days: int, max_expiry_days: int)
expiration(expiries: list[datetime])
expiring_after(date), expiring_before(date)
zero_dte()                       # contracts that expire today
contracts(list[Symbol])  /  contracts(selector: Callable[[list[Symbol]], list[Symbol]])
```
Also valid `set_filter` forms [DOC]:
```python
option.set_filter(min_strike=-1, max_strike=1)
option.set_filter(min_expiry=timedelta(days=0), max_expiry=timedelta(days=30))
option.set_filter(min_strike=-1, max_strike=1, min_expiry=timedelta(days=0), max_expiry=timedelta(days=30))
option.set_filter(lambda u: u.calls_only())
```
(The docs page prints one of these with the typo `maxExpiry=`; the Python snake_case name is `max_expiry`. The older positional form `set_filter(-2, 2, 0, 90)` also appears in the AlgoSeek dataset page.)

Notes
- `include_weeklys()` is obsolete. Weekly contracts are included by default [SRC: marked `[Obsolete("IncludeWeeklys is obsolete because weekly contracts are now included by default.")]`]. It still appears in old docs/examples. Do not teach it; use `standards_only()` for the monthly (third Friday) contracts.
- For SPY monthly expiries: `universe.standards_only().strikes(-5, 5).expiration(0, 45)`. [SRC] says to call `standards_only()` before `front_month()`/`back_months()` and the docs say in a universe filter `standards_only`/`weeklys_only` always run last. The exact SPY "monthly" combination is UNVERIFIED in a docs example; test that the chain is non-empty.
- If no standard expirations exist in the selected window, LEAN falls back to weeklys [SRC: OptionChainIncludeWeeklysByDefaultRegressionAlgorithm.py].

### 2.3 Greeks, IV and open interest filters [DOC]
```
iv(min, max) / implied_volatility(min, max)
d(min, max) / delta(min, max)
g(min, max) / gamma(min, max)
r(min, max) / rho(min, max)
v(min, max) / vega(min, max)
t(min, max) / theta(min, max)
oi(min, max) / open_interest(min, max)
```
```python
option.set_filter(lambda u: u.delta(0.25, 0.75))
option.set_filter(lambda u: u.iv(0, 20).expiration(0, 90))
```
Rules
- These use the daily pre-calculated Greeks from the end of the previous trading day (the Option Universe dataset). You cannot customize them.
- The IV unit in the docs example `iv(0, 20)` is described as "below 20%", while other docs examples use `implied_volatility(1, 3)` and Lean's regression uses `1.0..3.0` (fractions, i.e. 100%-300%). The unit (fraction vs percent) is ambiguous in the docs. UNVERIFIED: test with a print before relying on it.
- Theta units are inconsistent between docs (`theta(-2.0, -0.5)`) and the LEAN regression (`-730.0, -182.5`). UNVERIFIED: do not filter on theta without checking real values.
- Delta of puts is negative. `delta(0.35, 0.75)` selects calls only. For puts use a negative range such as `delta(-0.75, -0.35)`. (The doc example comment says "0.4 Delta will only appear in call contracts".)
URL: WA/securities/asset-classes/equity-options/requesting-data/universes.md#04-Filter-by-Implied-Volatility-and-Greeks ; example source Algorithm.Python/OptionUniverseFilterGreeksRegressionAlgorithm.py

### 2.4 Built-in strategy filters [DOC]
Signatures (identical for equity and index options):
```
naked_call(min_days_till_expiry, strike_from_atm)
naked_put(min_days_till_expiry, strike_from_atm)
call_spread(min_days_till_expiry, higher_strike_from_atm, lower_strike_from_atm)
put_spread(min_days_till_expiry, higher_strike_from_atm, lower_strike_from_atm)
call_calendar_spread(strike_from_atm, min_near_days_till_expiry, min_far_days_till_expiry)
put_calendar_spread(...same...)
strangle(min_days_till_expiry, higher_strike_from_atm, lower_strike_from_atm)
straddle(min_days_till_expiry)
protective_collar(min_days_till_expiry, higher_strike_from_atm, lower_strike_from_atm)
conversion(min_days_till_expiry, strike_from_atm)
call_butterfly / put_butterfly (min_days_till_expiry, strike_spread)
iron_butterfly(min_days_till_expiry, strike_spread)
iron_condor(min_days_till_expiry, near_strike_spread, far_strike_spread)
box_spread(min_days_till_expiry, strike_spread)
jelly_roll(strike_from_atm, min_near_days_till_expiry, min_far_days_till_expiry)
call_ladder / put_ladder(min_days_till_expiry, higher_strike_from_atm, middle_strike_from_atm, lower_strike_from_atm)
```
Docs examples:
```python
option.set_filter(lambda u: u.straddle(30))
option.set_filter(lambda u: u.strikes(-20, 20).expiration(0, 30).iron_condor(30, 5, 10))
option.set_filter(lambda u: u.expiration(0, 0).strangle(30, 5, -10))   # 0DTE strangle
```
Rules
- `min_days_till_expiry` picks the first expiry at least that many days away. `straddle(30)` returns the ATM call and put of the first expiry at least 30 days out. Note `expiration(0, 0).strangle(30, ...)` is a docs example; with a 0DTE window and a 30-day minimum these may conflict. For a same-day strategy use `expiration(0, 0)` plus manual strike selection, or `straddle(0)`. UNVERIFIED whether `expiration(0,0).straddle(0)` returns the same-day straddle; test it.
- The strike spreads are in dollars from ATM (`strike_from_atm`), see the filter table in the docs.
- Defaults in [SRC]: `straddle(min_days_till_expiry=30)`, `strangle(30, 5, -5)`, `iron_condor(30, 5, 10)`.
URL: WA/securities/asset-classes/equity-options/requesting-data/universes.md#02-Filter-by-Investment-Strategy

### 2.5 Selecting 0DTE contracts [DOC]
Rule: with SPXW, `expiration(0, 0)` or `zero_dte()` selects contracts that expire today.
```python
# Equity (SPY) 0DTE from docs
option = self.add_option("SPY")
option.set_filter(lambda u: u.expiration(0, 0).strikes(-10, 10))

# Index (SPXW) 0DTE from docs
index_option = self.add_index_option(index.symbol, 'SPXW')
index_option.set_filter(lambda u: u.expiration(0, 0).strikes(-3, 3))
```
Important caveats
- The universe filter runs at the first bar of the day. The strikes are chosen around the underlying price at that moment. If you trade at 10:00 and the index moved since the open, ATM may have moved by several strikes. [Inference from "filter runs at the first time step of each day"; UNVERIFIED as an explicit docs rule.] Use a wider strike window (for example `strikes(-20, 20)`), or use the intraday method in 2.7.
- The docs show a cleaner 0DTE pattern: read the daily chain with `self.option_chain(...)` before the open and subscribe only the contracts you need (see handling-data Example 1 in section 3.4).

### 2.6 Performance [DOC]
- Set `self.universe_settings.asynchronous = True` before adding the universe. Default is False. Rules for async filters: do not make history requests inside the filter; do not read portfolio/securities/transactions inside it; do not modify a class variable that the filter also updates elsewhere.
- The strikes/expiration `set_filter` forms "run asynchronously by default" [DOC].
- Use narrow `strikes` and `expiration` windows. SPXW has many strikes and expiries; "single week ahead since there are many SPXW contracts and we want to preserve performance" [SRC comment in BasicTemplateSPXWeeklyIndexOptionsAlgorithm.py].
- Subscribe to minute resolution only when needed. Use `Resolution.HOUR` or `DAILY` for the option if intraday data is not needed (still must be >= underlying resolution).
URL: WA/universes/settings.md#09-Asynchronous-Selection

### 2.7 Filter inside `on_data` or on a schedule
Chain filters also exist on the chain objects: `chain.calls_only().expiration(20, 40).strikes(-3, 3)`, `chain.iron_condor(30, 5, 10)`, `chain.where(lambda c: c.open_interest > 100)`. [DOC: "OptionChain objects provide the same filter methods as Option universe selection"; each returns a new `OptionChain`].
URL: WA/universes/index-options.md#07-Navigate-Intraday-Option-Chains

---

## 3. Getting the chain and contract data

### 3.1 `slice.option_chains` (intraday, for subscribed contracts) [DOC]
```python
def on_data(self, slice: Slice) -> None:
    chain = slice.option_chains.get(self._symbol)     # canonical symbol; None/empty if no data
    if chain:
        for contract in chain:                          # iterate OptionContract objects
            strike = contract.strike
            expiry = contract.expiry
            right = contract.right                      # OptionRight.CALL / OptionRight.PUT
            bid = contract.bid_price
            ask = contract.ask_price
            last = contract.last_price
            oi = contract.open_interest
            iv = contract.implied_volatility
            delta = contract.greeks.delta
        spot = chain.underlying.price
        contracts = chain.contracts                     # dict-like: symbol -> OptionContract
```
Rules
- The `OptionChain` holds only the contracts in your universe (the filtered ones).
- Always `chain.get(...)` and `if chain:`. The chain can be missing in a slice.
- `OptionContract` members seen in LEAN source [SRC]: `strike`, `right`, `style`, `expiry`, `theoretical_price`, `implied_volatility`, `greeks`, `open_interest`, `last_price`, `volume`, `bid_price`, `bid_size`, `ask_price`, `ask_size`, `underlying_last_price`, `days_to_expiry`, `symbol`, `id` (contract.id.strike_price, contract.id.date, contract.id.option_right, contract.id.option_style).
- `contract.greeks.delta/gamma/theta/vega/rho` [DOC for delta; the Greeks object carries all five, see section 4].
- LEAN calculates Greeks and IV lazily. Reading `contract.greeks` alone does nothing; reading `contract.greeks.delta` triggers the calculation. Read Greeks only when you need them. [DOC]
- Open interest is calculated once per day. [DOC]
- In the chain, bid/ask come from the QuoteBar close, last price from the TradeBar close [SRC]. For prices, `slice.quote_bars.get(contract_symbol)` gives `bid.close` and `ask.close`. [DOC]
URL: WA/securities/asset-classes/index-options/handling-data.md ; WA/securities/asset-classes/equity-options/handling-data.md

### 3.2 `self.option_chain(symbol)` (daily snapshot of all listed contracts) [DOC + SRC]
Signature [SRC, QCAlgorithm.OptionChain]: `option_chain(symbol, flatten=False)`. `symbol` can be the canonical option symbol or the underlying symbol. Returns an `OptionChain` for the current algorithm date. It carries daily pre-calculated data (close, open interest, IV, Greeks) as of the end of the previous trading day, for ALL tradable contracts, not just those in your filter. [DOC]
```python
# DataFrame form (flatten=True). Index = contract Symbol.
chain = self.option_chain(self._underlying, flatten=True).data_frame
expiry = chain.expiry.min()
symbol = chain[
    (chain.expiry == expiry) &
    (chain.right == OptionRight.CALL) &
    (chain.delta < 0.7) & (chain.delta > 0.3)
].sort_values('openinterest').index[-1]
```
DataFrame columns verified in docs: `expiry`, `strike`, `right`, `delta`, `openinterest`, `underlyinglastprice`, and the index is the contract `Symbol`. Other columns likely follow the same lower-case naming (`gamma`, `impliedvolatility`, `close`): UNVERIFIED names; print `df.columns` once and tell the student to do the same.

```python
# Iteration form (objects)
for option_universe in self.option_chain(self._symbol, flatten=True):
    close = option_universe.close
    oi = option_universe.open_interest
    delta = option_universe.greeks.delta
```
For SPXW pass the SPXW canonical symbol, for example `option.symbol` from `add_index_option("SPX", "SPXW")` or `Symbol.create_canonical_option(spx, "SPXW", Market.USA, "?SPXW")`. Passing the bare SPX index symbol may return the standard SPX chain: UNVERIFIED. [DOC examples use the canonical SPXW symbol: `self.option_chain(self.spxw.symbol)`.]

Pitfalls [DOC]
- `option_chain` previously was `option_chain_provider.get_option_contract_list`. Old code is outdated.
- Use it in a scheduled event before the open (for example `time_rules.at(9, 0)`) so contracts are known when trading starts.
- The docs' examples show two iteration styles for the same call: objects with `.expiry`, `.strike`, `.right`, `.symbol` (current) and `.id.date`, `.id.strike_price`, `.id.option_right` (older Symbol style). Both patterns appear in the docs. Use the first, and check with a print.
URLs: WA/universes/equity-options.md#06-Navigate-Daily-Option-Chains (heading text "Navigate Daily Option Chains") ; WA/securities/asset-classes/index-options/requesting-data/individual-contracts.md

### 3.3 Option universe history (daily Greeks and OI back in time) [DOC]
```python
option = self.add_index_option('SPX', 'SPXW')
history_df = self.history(option.symbol, 5, flatten=True)         # DataFrame
history = self.history[OptionUniverse](option.symbol, 5)          # objects
for chain in history:
    for contract in chain:
        symbol = contract.symbol
        expiry = contract.id.date
        strike = contract.id.strike_price
        price = contract.close
        iv = contract.implied_volatility
        delta = contract.greeks.delta
```
Rules: returns the entire chain per trading day, not just filtered contracts. Greeks and IV are the daily pre-calculated end-of-previous-day values. For intraday values use option indicators (section 4).
URL: WA/universes/index-options.md#10-Historical-Data

### 3.4 Example: 0DTE contracts from the daily chain (docs) [DOC]
```python
class IndexOptionHandlingDataAlgorithm(QCAlgorithm):
    def initialize(self) -> None:
        self.set_start_date(2024, 9, 1)
        self.set_end_date(2024, 12, 31)
        self.set_cash(100000000)
        self.contracts = []
        self.spxw = self.add_index_option("SPX", "SPXW")
        self.spxw.set_filter(lambda x: x.expiration(0, 3).strikes(-5, 5))
        self.schedule.on(
            self.date_rules.every_day(self.spxw.symbol),
            self.time_rules.at(9, 0),
            self.update_contracts
        )

    def update_contracts(self) -> None:
        # All contracts that expire today are cash-settled after the close.
        contracts = self.option_chain(self.spxw.symbol)
        self.contracts = [x.symbol for x in contracts
            if x.expiry < self.time + timedelta(1) and
            abs(x.underlying_last_price - x.strike) < 10]
```
URL: WA/securities/asset-classes/index-options/handling-data.md (Example 1)

---

## 4. Greeks and implied volatility

### 4.1 Where values come from [DOC]
Three sources, and they differ:
1. Universe filter, `option_chain()` and `history(option.symbol, ...)` give the daily pre-calculated Greeks and IV from the QuantConnect Option Universe dataset (end of previous trading day). Equity options: forward tree model. Index options: the docs page says Black-Scholes in the key-concepts page, while the dataset page says forward tree for the index universe. The two docs pages disagree; treat the model as "QuantConnect's own implementation, accounting for interest rate and dividends" and do not assert which. The dataset page also says the values equal the daily Option indicators with mirror options.
2. `contract.greeks` / `contract.implied_volatility` in `slice.option_chains` come from the option's price model (`option.price_model`), computed live on each slice. These differ from source 1.
3. Option indicators (`self.iv`, `self.d`, `self.g`, `self.v`, `self.t`, `self.r`) calculate intraday values the same way as source 1 but from current prices.
URLs: WA/securities/asset-classes/index-options/greeks-and-implied-volatility/key-concepts.md ; WA/reality-modeling/options-models/pricing.md ; WA/datasets/quantconnect/us-index-option-universe.md ; WA/datasets/quantconnect/us-equity-option-universe.md

### 4.2 Price models [DOC]
- Default price model: `OptionPriceModels.binomial_cox_ross_rubinstein()` for American options (SPY), `OptionPriceModels.black_scholes()` for European options (SPX, SPXW).
- New models since 2026-02-19: `OptionPriceModels.binomial_cox_ross_rubinstein()` (American and European), `OptionPriceModels.black_scholes()` (European only), `OptionPriceModels.forward_tree()` (American and European). Legacy QuantLib models live in `OptionPriceModels.QuantLib.*` (for example `OptionPriceModels.QuantLib.binomial_cox_ross_rubinstein()`).
- Setting a model with an incompatible style (for example `black_scholes` on SPY) throws an exception.
- Disable pricing: `OptionPriceModels.null()` (IV and Greeks become 0). Use only if you do not need Greeks; it saves CPU.
- Set it on the Option object returned by `add_option`/`add_index_option`; it applies to all contracts in the universe.

```python
def initialize(self):
    spy_option = self.add_option("SPY")
    spy_option.price_model = OptionPriceModels.binomial_cox_ross_rubinstein()
    spx_option = self.add_index_option("SPX")
    spx_option.price_model = OptionPriceModels.black_scholes()
```
There is also `option.set_price_model(model)` (docs: `option.set_price_model(CustomOptionPriceModel())`). Alternatively set the model for every option in a security initializer:
```python
def initialize(self) -> None:
    self.add_security_initializer(self._custom_security_initializer)

def _custom_security_initializer(self, security: Security) -> None:
    if security.type == SecurityType.OPTION:
        security.price_model = OptionPriceModels.binomial_cox_ross_rubinstein()
```
(For index options the type is `SecurityType.INDEX_OPTION`; the docs example only shows `SecurityType.OPTION`; use the matching type for SPX.)
URL: WA/reality-modeling/options-models/pricing.md

Notes
- The IV initial guess uses the underlying's volatility model if it is warmed up; otherwise a Brenner-Subrahmanyam formula (legacy models). To use a warmed-up volatility model, call `self.set_warm_up(30, Resolution.DAILY)` (or warm in a security initializer). [DOC: reality-modeling/options-models/volatility/key-concepts.md]
- The risk-free rate and dividend yield default to LEAN's providers (US interest rate model, dividend yield provider). SPX has a dividend yield estimated via SPY ("We use SPY for SPX and QQQ for NDX"). [DOC]

### 4.3 Option indicators (intraday, customizable) [DOC]
Methods on `QCAlgorithm` (automatic indicators, they update themselves):
```
self.iv(symbol, mirror_option=None, risk_free_rate=None, dividend_yield=None, option_model=None, resolution=None)
self.d(symbol, mirror_option=None, ..., iv_model=None)      # delta
self.g(symbol, mirror_option=None, ..., iv_model=None)      # gamma
self.v(...)  # vega     self.t(...)  # theta     self.r(...)  # rho
```
- `mirror_option` is the opposite-right contract (same strike and expiry). It is used for put-call parity IV smoothing. By default the smoothing uses the contract in the pair that is at-the-money or out-of-the-money. Change with `indicator.set_smoothing_function(lambda iv, mirror_iv: (iv + mirror_iv) * 0.5)`.
- `option_model` default: `OptionPricingModelType.BINOMIAL_COX_ROSS_RUBINSTEIN` for equity options and `OptionPricingModelType.BLACK_SCHOLES` for index options. Other member used in docs: `OptionPricingModelType.FORWARD_TREE`. (Enum member spelling in docs: `FORWARD_TREE`.)
- Default `resolution` is the resolution of the contract subscription.
- The contract(s) and the underlying must be subscribed.
- Indicators with option indicator history: `self.indicator_history(self._iv, [underlying, option, mirror], 100, Resolution.MINUTE)`.
- For equity options, `indicator_history` requests prices in `SCALED_RAW` normalization.

```python
# Docs pattern: subscribe both legs of a strike, attach one indicator per leg
for call, put in pairs:
    contract1 = self.add_index_option_contract(call)
    contract2 = self.add_index_option_contract(put)
    contract1.iv = self.iv(call, put)
    contract2.iv = self.iv(put, call)
    contract1.d = self.d(call, put)
    contract2.d = self.d(put, call)

def on_data(self, slice: Slice) -> None:
    for canonical, chain in slice.option_chains.items():
        for symbol in chain:
            option = self.securities[symbol]
            indicator = option.iv           # IndicatorBase; value in .current.value
```
Check readiness: `indicator.is_ready`, value `indicator.current.value` (docs for ImpliedVolatility).
URL: WA/securities/asset-classes/index-options/greeks-and-implied-volatility/indicators.md ; WA/indicators/supported-indicators/implied-volatility.md

### 4.4 Which approach to recommend (tutor guidance)
This is a judgment drawn from the docs, not a docs statement.
- For selecting contracts (delta/IV filters, daily GEX snapshots): use the Option Universe data. Use `self.option_chain(canonical_symbol, flatten=True).data_frame` or the filter methods. It is dense, includes open interest, Greeks and IV for every listed contract, costs no subscriptions, and does not need warm-up.
- For GEX: gamma and open interest per contract are in that daily chain (docs show `delta` and `openinterest` columns; `gamma` is available as `greeks.gamma` on the objects). Compute GEX from the daily chain once per day. Do not subscribe to every SPXW contract to stream Greeks: it is very slow.
- For intraday Greeks of a few traded contracts (delta hedging, straddle monitoring): use `contract.greeks.delta` from `slice.option_chains`, or `self.d(...)` indicators with the mirror contract.
- Price model for SPY (American): binomial CRR (default). For SPX/SPXW (European): Black-Scholes (default). The forward tree is the model of the daily dataset.

### 4.5 GEX caution (not in docs)
The gamma exposure formula (for example gamma x open interest x 100 x spot, with calls positive and puts negative) is not part of the LEAN docs. Mark any formula the tutor gives as the student's/author's definition. The docs only provide the inputs (gamma, open interest, underlying price, multiplier 100 for SPX options per contract).
The contract multiplier is available as `security.symbol_properties.contract_multiplier` [DOC examples]. For SPX options it is 100 (UNVERIFIED in docs; confirm with a print).

---

## 5. Orders

### 5.1 Single contract orders [DOC]
- Quantity is in contracts. One contract controls 100 shares for SPY options; `market_order(symbol, 1)` buys one contract. Negative quantity sells (short).
- `self.market_order(contract.symbol, 1)`, `self.market_order(contract.symbol, -1)`, `self.buy(symbol, qty)`, `self.sell(symbol, qty)`, `self.set_holdings(symbol, weight)`, `self.liquidate(symbol)` all appear in docs examples.
- Equity share leg of a hedge or covered call: quantity is in shares, `contract_multiplier` (100) shares per contract: `self.market_order(self.aapl, self.securities[contract].symbol_properties.contract_multiplier)`.
- Check you traded a contract symbol, not the canonical symbol.
- Orders on a contract placed in the same time step you add it are only possible with `self.settings.seed_initial_prices = True`.
- Use `self.is_market_open(symbol)` before ordering [DOC example in iron condor page].
URL: WA/securities/asset-classes/index-options/handling-data.md (Example 3, `self.market_order(selected.symbol, 1)`)

### 5.2 Fills against bid/ask [DOC]
- Options use the `ImmediateFillModel` (default for non-equity assets). With QuoteBar data a market BUY fills at the ask close price (plus slippage) and a market SELL fills at the bid close price (minus slippage). If there is no quote data it uses trade data.
- Orders fill completely and immediately in backtests. No partial fills.
- Stale fills: if the latest data is older than the stale-price window, a minute-resolution order waits for new data or fills with a stale warning. Adjust with `self.settings.stale_price_time_span = timedelta(minutes=10)`.
- Combo market order example in docs: buy leg filled at ask close, sell leg at bid close.
- The `InteractiveBrokersBrokerageModel` uses `NullSlippageModel`. Default slippage for options with the default brokerage model is UNVERIFIED.
URLs: WA/reality-modeling/trade-fills/supported-models/immediate-model.md ; WA/reality-modeling/trade-fills/key-concepts.md ; WA/reality-modeling/brokerages/supported-models/interactive-brokers.md

### 5.3 `OptionStrategies` helpers (combo orders) [DOC + SRC]
Pattern: build the strategy with the canonical symbol, strike(s) and expiry, then call `self.buy(strategy, quantity)`. `quantity` is the number of strategy units and multiplies every leg.
- Strike and expiry must exist in the chain. Get them from the chain contracts.
- LEAN sends the legs as one combo order and groups them into a position group (lower margin).
- To close, call `self.liquidate()` or `self.sell(strategy, quantity)` with the same strategy; both are valid [docs: "liquidate_strategy ... close the position using the inverse strategy" in LEAN example LongAndShortStraddleStrategiesAlgorithm.py].

Signatures verified in LEAN source `Common/Securities/Option/OptionStrategies.cs`:
```
OptionStrategies.covered_call(canonical, strike, expiration)        # -1 call, +100 underlying shares per unit
OptionStrategies.protective_put(canonical, strike, expiration)      # +1 put, +100 underlying shares per unit
OptionStrategies.straddle(canonical, strike, expiration)            # BUY call + BUY put (long straddle)
OptionStrategies.short_straddle(canonical, strike, expiration)      # SELL call + SELL put
OptionStrategies.strangle(canonical, call_strike, put_strike, expiration)        # long strangle (call strike above put strike)
OptionStrategies.short_strangle(canonical, call_strike, put_strike, expiration)
OptionStrategies.iron_condor(canonical, long_put_strike, short_put_strike, short_call_strike, long_call_strike, expiration)
OptionStrategies.short_iron_condor(canonical, short_put_strike, long_put_strike, long_call_strike, short_call_strike, expiration)
```
(The Python names are the snake_case versions of the C# names; all are used in the docs pages listed below.)

IRON CONDOR NAMING TRAP (very important)
- LEAN `iron_condor` = long outer put, short inner put, short inner call, long outer call. That is the standard CREDIT iron condor that most traders call a "short iron condor". Strikes must be ascending: long_put < short_put <= short_call < long_call [SRC raises ArgumentException otherwise].
- LEAN `short_iron_condor` is the inverse (sells the outer wings, buys the inner strikes). It is a net debit.
- The docs page text for the two pages is confusing (it says the long iron condor "profits from a decrease in price movement"). The code for the standard credit condor is: `self.buy(OptionStrategies.iron_condor(symbol, far_put.strike, near_put.strike, near_call.strike, far_call.strike, expiry), 1)`.
- Same inversion risk on the "short" strategies: `short_straddle` and `short_strangle` do mean SELL the options (these are standard). To open a short straddle you call `self.buy(short_straddle, 1)`, as the docs do. Buying a "short" strategy object opens the short position.
URL: WA/trading-and-orders/option-strategies/long-iron-condor.md ; .../short-iron-condor.md

Doc example, short straddle on the nearest expiry (equity):
```python
def initialize(self) -> None:
    self.set_start_date(2024, 9, 1)
    self.set_end_date(2024, 12, 31)
    self.set_cash(100000)
    self.universe_settings.asynchronous = True
    option = self.add_option("GOOG")
    self._symbol = option.symbol
    option.set_filter(lambda universe: universe.straddle(30))

def on_data(self, slice: Slice) -> None:
    if self.portfolio.invested:
        return
    chain = slice.option_chains.get(self._symbol, None)
    if not chain:
        return
    expiry = min([x.expiry for x in chain])
    strike = sorted(chain, key=lambda x: abs(x.strike - chain.underlying.price))[0].strike
    short_straddle = OptionStrategies.short_straddle(self._symbol, strike, expiry)
    self.buy(short_straddle, 1)
```
URL: WA/trading-and-orders/option-strategies/short-straddle.md

Doc example, short strangle:
```python
short_strangle = OptionStrategies.short_strangle(self._symbol, call.strike, put.strike, expiry)
self.buy(short_strangle, 1)
```
URL: WA/trading-and-orders/option-strategies/short-strangle.md

Doc example, iron condor selection (credit condor in LEAN naming):
```python
iron_condor = OptionStrategies.iron_condor(
    self._symbol, far_put.strike, near_put.strike, near_call.strike, far_call.strike, expiry)
self.buy(iron_condor, 2)
```
URL: WA/trading-and-orders/option-strategies/long-iron-condor.md

Doc example, covered call (equity):
```python
covered_call = OptionStrategies.covered_call(self._symbol, atm_call.strike, expiry)
self.buy(covered_call, 1)        # sells 1 call and buys 100 shares
```
URL: WA/trading-and-orders/option-strategies/covered-call.md

Protective put: `OptionStrategies.protective_put(self._symbol, strike, expiry)` then `self.buy(...)` [SRC signature; docs page: WA/trading-and-orders/option-strategies/protective-put.md].

Note: a doc typo: the long strangle page uses `slice.option_chain.get(...)` (singular). The correct property is `slice.option_chains`.

### 5.4 Combo orders with `Leg` (Approach B) [DOC]
```python
legs = [
    Leg.create(atm_call.symbol, -1),
    Leg.create(atm_put.symbol, -1)
]
self.combo_market_order(legs, 1)
```
Rules [DOC]
- Combo market orders work only for option contracts (and the underlying leg when the strategy includes one, as in the covered call example `Leg.create(chain.underlying.symbol, chain.underlying.symbol_properties.contract_multiplier)`).
- At least one leg positive and one negative.
- Leg quantity = ratio. The `quantity` argument = global multiplier and direction.
- Insufficient capital: order rejected. Orders are synchronous and fill immediately by default.
- `combo_limit_order(legs, quantity, limit_price)` and `combo_leg_limit_order(...)` also exist (docs links); signatures not read in this reference: UNVERIFIED here, see WA/trading-and-orders/order-types/combo-limit-orders.md.
- Keep the tag as a keyword: `self.combo_market_order(legs, quantity, tag="Entry")`. The `asynchronous` argument comes before `tag`.
- If you place a combo order in the last minute of regular hours it can be converted to a market-on-open order.
- Interactive Brokers brokerage model supports combo market and combo limit orders for Equity Options and Index Options.
URL: WA/trading-and-orders/order-types/combo-market-orders.md

### 5.5 Buying power check before a combo [DOC]
```python
requests = self.order_factory.option_strategy_order(option_strategy, 2)
```
See WA/reality-modeling/buying-power.md#... ("Check Requirements of Option Strategy Orders") for the full pattern.

---

## 6. Expiry, exercise, assignment

### 6.1 Equity options (SPY): physical settlement [DOC]
- American style: can be exercised any time. Long ITM options at expiry are automatically exercised. When a long call is exercised you receive 100 shares per contract at the strike; puts deliver shares short (sell). The exercise order event has `OrderType.OPTION_EXERCISE`.
- Assignment simulation (backtest): the default `DefaultOptionAssignmentModel` scans the portfolio every hour. It considers American options within 4 days of expiry. If your short option is at least 5% in the money and the exercise would be profitable after fees, it is exercised against you (you get assigned). Assignment on a short call delivers short shares (you are short 100 shares per contract) unless you hold shares (covered call); assignment on a short put gives you long shares.
- Disable early assignment: `security.set_option_assignment_model(NullOptionAssignmentModel())` (set it in a security initializer, or `option.set_option_assignment_model(...)` right after `add_option`).
- Exercise model default `DefaultExerciseModel`: fills exercise orders in full with zero fees. Custom: `security.set_option_exercise_model(...)`.
- There is no fee to exercise (IB fee model).
- `self.exercise_option(contract_symbol, quantity)` exercises a LONG American position. European options cannot be exercised before expiry. Not supported for cash-settled options with the IB model.

Handle assignment:
```python
def on_assignment_order_event(self, assignment_event: OrderEvent) -> None:
    # Liquidate the assigned SPY shares (docs, short straddle example)
    self.market_order(
        assignment_event.symbol.underlying,
        -assignment_event.quantity * self._option.symbol_properties.contract_multiplier
    )
```
`on_assignment_order_event` receives order events for option assignments; `on_order_event` receives all events. `order_event.is_assignment` is True for assignment fills. [DOC]
In the docs example the quantity sign convention is from the assignment event; verify with a backtest print.

Close before expiry (equity) [DOC patterns]:
```python
# Scheduled event: close 1 minute before the close on expiry day
self.schedule.on(self.date_rules.every_day(self.spy),
                 self.time_rules.before_market_close(self.spy, 1),
                 self.exit_position)

def exit_position(self):
    self.liquidate()     # or remove_option_contract(leg.symbol, "Exit position")
```
- `remove_option_contract(symbol)` liquidates the position and cancels orders. The docs' 0DTE bull-put-spread example uses it "to avoid option assignment and overnight risk".
URLs: WA/trading-and-orders/order-types/option-exercise-orders.md ; WA/reality-modeling/options-models/assignment.md ; WA/reality-modeling/options-models/exercise.md ; WA/trading-and-orders/order-events.md

### 6.2 Index options (SPX/SPXW): cash settlement [DOC + SRC]
- Cash-settled, European: no shares change hands, no early assignment. [DOC: the docs dataset pages say Index options are exclusively European-style; the exercise page says European options are assigned on the day of expiration; the docs example says "We do not need to liquidate or handle settlement since all contracts are cash-settled after market close".]
- At expiry LEAN processes an automatic exercise (ITM long) or assignment (ITM short) and applies cash: settlement amount = intrinsic value of the option based on the underlying close x multiplier x quantity [SRC OptionPortfolioModel: `cashQuantity = -option.GetIntrinsicValue(underlying.Close) * option.ContractUnitOfTrade * optionQuantity`]. OTM contracts expire worthless at zero cost.
- The order events you will see for a held-to-expiry short ITM call (LEAN regression IndexOptionShortCallITMExpiryRegressionAlgorithm): the entry fill and an "Option assignment" event with `order_event.is_assignment` True. The delisting warning arrives on the expiry date and the delisted event the next day 00:00 [SRC test asserts].
- To hold a 0DTE position to cash settlement, do nothing: no close order is needed. `self.liquidate()` at 15:45 would instead close at market bid/ask.
- Exact clock time at which LEAN applies the settlement and the exact price it uses (index close at what minute) is not stated in the docs: UNVERIFIED. For SPXW (PM-settled, based on the SPX close), the official settlement is the SPX closing level; LEAN uses `underlying.Close` of the index at processing [SRC]. Do not promise the student the exact CBOE settlement value without a test backtest.
- The `Option` object offers `get_pay_off(underlying_price)`, `get_intrinsic_value(underlying_price)`, `out_of_the_money_amount(underlying_price)`, `is_auto_exercised(underlying_price)` [DOC] to compute expected settlement.
- If your algorithm only wants to hold to expiry, make sure the portfolio is not margin-called mid-day: see section 7.

Do-nothing pattern for a 0DTE held to settlement:
```python
# 10:00 New York: sell the straddle; no exit code needed (cash settlement at expiry)
self.schedule.on(self.date_rules.every_day(self._spx),
                 self.time_rules.at(10, 0),
                 self._sell_straddle)
```
URLs: WA/securities/asset-classes/index-options/handling-data.md (Example 1 comments) ; Lean `Algorithm.Python/IndexOptionShortCallITMExpiryRegressionAlgorithm.py` ; Lean `Common/Securities/Option/OptionPortfolioModel.cs`

---

## 7. Margin, buying power, fees

### 7.1 Margin model [DOC + SRC]
- Default buying power model for Equity Options and Index Options: `OptionMarginModel`. For multi-leg strategies LEAN groups the legs into a position group with a lower requirement: "these positions compose a bull call spread with a margin requirement of $0" (docs example). Option strategies recognised by LEAN (the strategy list) get strategy-level margin; unsupported combos fall back to per-leg margin. Keep the combos to the supported list for correct margin. [DOC]
- Long options: zero maintenance margin, initial requirement = premium paid.
- Short (naked) options in `OptionMarginModel` [SRC, simplified]: requirement = option value + qty x max(10% x underlying-value-or-strike, 20% (equity) or 15% (index) x underlying value - OTM amount). So a short SPX straddle consumes significant buying power. Margin for a short straddle as one position group: UNVERIFIED in docs.
- `option.leverage` cannot be changed.
- To skip LEAN's margin validation: `self.portfolio.set_positions(SecurityPositionGroupModel.NULL)` [DOC, "NullSecurityPositionGroupModel"]. Use with care.
- Margin calls: `self.portfolio.set_margin_call_model(MarginCallModel.NULL)` disables margin-call liquidation (used in LEAN regression tests for index options).
- Size spreads to buying power with `order_factory.option_strategy_order` and the position-group buying power API (docs Example 3, "Size Option Spreads to Buying Power").
- Set `self.set_cash(...)` large enough: SPX options are ~100 x index points (a 5,000-point index = $500,000 notional per contract).
URLs: WA/reality-modeling/buying-power.md ; WA/reality-modeling/margin-calls.md ; Lean `Common/Securities/Option/OptionMarginModel.cs`

### 7.2 Brokerage model and fees (Interactive Brokers) [DOC]
```python
self.set_brokerage_model(BrokerageName.INTERACTIVE_BROKERS_BROKERAGE, AccountType.MARGIN)
```
- `InteractiveBrokersFeeModel` fee for equity options and index options, per contract, based on monthly volume and premium (LEAN uses the lowest-volume tier by default):

| Monthly contracts | Premium ($) | Fee per contract ($) |
|---|---|---|
| <= 10,000 | < 0.05 | 0.25 |
| <= 10,000 | 0.05 to < 0.10 | 0.50 |
| <= 10,000 | >= 0.10 | 0.65 |
| 10,000 to 50,000 | < 0.05 | 0.25 |
| 10,000 to 50,000 | >= 0.05 | 0.50 |
| 50,000 to 100,000 | any | 0.25 |
| > 100,000 | any | 0.15 |

- Premium used for the fee tier: market buy = ask, market sell = bid; limit orders use limit price.
- No fee to exercise options.
- To set a higher tier: `security.set_fee_model(InteractiveBrokersFeeModel(monthly_options_trade_amount_in_contracts=...))`.
- Equity shares at IB: $0.005/share, $1 minimum, max 1% of trade value. Relevant to delta hedging with SPY shares.
- Equity options on cash accounts use delayed settlement (T+1) under the IB model.
URLs: WA/reality-modeling/transaction-fees/supported-models.md#13-Interactive-Brokers-Model ; WA/reality-modeling/brokerages/supported-models/interactive-brokers.md

### 7.3 Position sizing
- Option order size is in contracts. Compute contracts from risk or capital: `int(self.portfolio.total_portfolio_value * weight / (price * 100))` pattern appears in the docs delta-hedge example (section 9).
- `set_holdings(contract_symbol, -0.05)` is used in docs examples (weights are fractions of portfolio value; for options this uses the option premium value, not notional). Treat this as UNVERIFIED for risk sizing; prefer explicit contract counts.

---

## 8. Market hours and the 0DTE clock

### 8.1 Hours in LEAN's market-hours database [SRC]
Source: Lean `Data/market-hours/market-hours-database.json` (the docs Market Hours pages are interactive and could not be read as text; they link to the same data).

| Item | Exchange time zone | Regular session |
|---|---|---|
| Index SPX | America/Chicago | 08:30-15:15 CT = 09:30-16:15 ET |
| IndexOption SPX | America/Chicago | 08:30-15:15 CT = 09:30-16:15 ET (pre-market 00:00-08:15 CT and post-market 15:15-16:00 and 19:15-24:00 CT exist as non-regular states) |
| IndexOption SPXW | America/Chicago | same as SPX options |
| Option (equity options, e.g. SPY) | America/New_York | 09:30-16:00 ET |
| Equity SPY | America/New_York | 09:30-16:00 ET (pre 04:00, post to 20:00) |

Rules
- SPX/SPXW trade until 16:15 ET (15:15 CT). Pitfall: do not use `time_rules.before_market_close("SPY", ...)` to time SPXW exits; use the SPX/SPXW symbol: `self.time_rules.before_market_close(spxw_symbol, 5)`.
- The docs/DB list no early-close days for SPX/SPXW options, but the equity calendar has early closes (for example 2025-12-24 at 13:00). Behavior of SPXW on early-close days is UNVERIFIED in docs: test.
- The SPXW daily contract of a given date expires that day. Data includes it "Tradable on Expiry Day" [DOC dataset table].
- Algorithm time is New York by default. `self.time_rules.at(10, 0)` fires at 10:00 New York (exchange 09:00 Chicago). If you change `set_time_zone`, the 10:00 moves accordingly; pass an explicit zone to be safe: `self.time_rules.at(10, 0, 0, TimeZones.NEW_YORK)` (the `at(h, m, s, time_zone)` overload is in the docs; the name `TimeZones.NEW_YORK` is UNVERIFIED in the page I read, but `TimeZones.CHICAGO` and `TimeZones.UTC` are shown).
- Options trade only in regular hours in the data (dataset says Market Hours: regular only). Quotes/trades outside regular hours do not exist in the AlgoSeek data, so prices there are 0 or stale. Do not trade outside regular hours. [DOC: dataset summary "Regular Only"]
- SPXW PM settlement: the dataset docs say nothing about AM vs PM settlement. SPXW is the PM-settled family (cash settlement based on SPX close at 16:00 ET) per CBOE rules, but this is not a LEAN-docs statement: UNVERIFIED in LEAN docs. LEAN's behavior at settlement is described in 6.2.
URL: WA/securities/asset-classes/index-options/market-hours.md (interactive; data from Lean market-hours-database.json)

### 8.2 Scheduling the 10:00 entry
```python
spx = self.add_index("SPX").symbol
option = self.add_index_option(spx, "SPXW")
option.set_filter(lambda u: u.expiration(0, 0).strikes(-20, 20))   # wide window: filter runs at first bar of the day
self._canonical = option.symbol

self.schedule.on(
    self.date_rules.every_day(spx),
    self.time_rules.at(10, 0),
    self._enter
)
```
Then in `_enter`, read the live chain: `chain = self.current_slice.option_chains.get(self._canonical)` (`current_slice` is documented: "To access the Slice outside of on_data, use the current_slice property of your algorithm"). Or place the order from `on_data` after 10:00 with a "traded today" flag. [Scheduled-event + current_slice usage is composed from docs facts; the exact combination is UNVERIFIED in a single docs example.]

---

## 9. Delta hedging with SPY shares (docs example)

Documented example (Equity Options > Handling Data > Example 4, "Delta-Hedged Short Straddle"). Key mechanics, adapted minimally:
- Sell an ATM straddle with `OptionStrategies.short_straddle(...)` and `self.buy(strategy, qty)`.
- On each slice, sum the delta of the option legs from the chain: `contract.greeks.delta` (per share).
- Net delta (in shares) = shares held + sum(position quantity x contract delta x 100).
- Hedge: `self.market_order(self._spy, int(round(-net_delta)))`, with a minimum-share threshold, a re-hedge band and a time delay to avoid over-trading.
- Close the strategy before expiry with a scheduled event and `self.liquidate()`; handle assignment in `on_order_event` (`order_event.is_assignment`).

Minimal adapted version (iterates held option contracts directly, which avoids the `option_legs` attribute used in the docs example):
```python
class DeltaHedgedShortStraddle(QCAlgorithm):
    def initialize(self) -> None:
        self.set_start_date(2024, 9, 1)
        self.set_end_date(2024, 12, 31)
        self.set_cash(1_000_000)
        self.settings.seed_initial_prices = True
        self._spy = self.add_equity("SPY", data_normalization_mode=DataNormalizationMode.RAW)
        option = self.add_option(self._spy.symbol)
        option.set_filter(lambda u: u.straddle(30))
        self._canonical = option.symbol
        self._next_hedge = datetime.min
        self._min_shares = 30

    def on_data(self, slice: Slice) -> None:
        chain = slice.option_chains.get(self._canonical)
        if not chain:
            return
        if not self.portfolio.invested:
            expiry = min(x.expiry for x in chain)
            strike = min(chain, key=lambda x: abs(x.strike - chain.underlying.price)).strike
            self.buy(OptionStrategies.short_straddle(self._canonical, strike, expiry), 1)
            return
        # Net delta in shares: SPY shares + sum(option quantity * delta * multiplier)
        net_delta = self._spy.holdings.quantity
        for contract in chain:
            holding = self.portfolio[contract.symbol]
            if holding.invested:
                net_delta += holding.quantity * contract.greeks.delta * 100
        if self.time >= self._next_hedge and abs(net_delta) >= self._min_shares:
            self.market_order(self._spy.symbol, int(round(-net_delta)), tag="delta hedge")
            self._next_hedge = self.time + timedelta(hours=4)

    def on_order_event(self, order_event: OrderEvent) -> None:
        if order_event.status == OrderStatus.FILLED and order_event.is_assignment:
            self.log(f"Assigned: {order_event.symbol} qty {order_event.quantity}")
```
Status of this adapted code: composed from documented API calls; not backtested here. It is written, not executed.
Docs example caveats: the example is not a complete risk-managed strategy, and it relies on `self.set_warm_up(timedelta(45))`, `self._short_straddle.option_legs` and `leg.symbol` (attributes on `OptionStrategy`): UNVERIFIED beyond that docs page.
URL: WA/securities/asset-classes/equity-options/handling-data.md (Example 4)

For a 0DTE index straddle delta hedging uses the underlying index only through a tradable proxy (SPX is not tradable). Use SPY shares (as the program does) or SPX options; SPY/SPX delta mapping (SPX points to SPY dollars, about 1/10 ratio) is not part of the docs. UNVERIFIED.

---

## 10. Pitfalls documented by QuantConnect (and from the source)

1. Underlying must be RAW. Strike prices are raw; adjusted data breaks ATM selection. [DOC]
2. Option data is minute at the finest in backtests; second only live. No tick. [DOC]
3. Underlying resolution must be <= option resolution (finer or equal). [DOC]
4. The universe filter runs once per day at the first bar. New contracts arrive in the next slice. Chains can be empty in the first slice(s). Guard with `if chain:`. Use `self.settings.seed_initial_prices = True` so the underlying price exists when the filter first runs. [DOC]
5. Newly added contracts (`add_option_contract`) have no data until the next slice and you cannot trade them in the same slice unless prices are seeded. [DOC]
6. Greeks/IV are computed only when you access them (`greeks.delta`). Accessing them for a large chain is slow. [DOC]
7. Greeks from the universe/`option_chain()` are previous-day end-of-day values. Greeks in `slice.option_chains` come from the price model. They differ. For GEX use one source consistently. [DOC]
8. Option indicators need both the call and the mirror put (for IV smoothing) plus the underlying subscribed. They are not ready on the first bar. Check `is_ready`. For historic values use `indicator_history`. [DOC]
9. Open interest updates once per day. Do not expect intraday changes. [DOC]
10. Quote and trade data are separate. Use `slice.quote_bars` for bid/ask, `slice.bars` for last trade. A contract that does not trade will not be in `slice.bars`. [DOC]
11. Fill-forward is on by default, so zero volume bars and stale prices can appear on illiquid strikes; stale fills happen when data is more than an hour old. [DOC]
12. Prices are zero or missing outside regular hours; options trade only in regular hours in the dataset. [DOC dataset page "Regular Only"]
13. Iron condor naming is inverted relative to common usage (see 5.3). [SRC + DOC]
14. `slice.option_chain` (singular) is a typo that appears in one docs page. Use `slice.option_chains`. [DOC typo]
15. `include_weeklys()` is obsolete. `contract_multipliers` (plural) in the docs wheel example is a typo for `contract_multiplier`. [DOC typo]
16. Docs inconsistency: some examples call `add_option_contract` for index options, others `add_index_option_contract`. Prefer `add_index_option_contract` for index options. [DOC]
17. If you hold an equity option when the underlying has a corporate action, LEAN closes the position. [DOC]
18. Early assignment of short American options happens in backtests (hourly scan, 5% ITM within 4 days of expiry). For SPY strategies, either close before expiry, handle `on_assignment_order_event`, or disable assignment with `NullOptionAssignmentModel`. SPX/SPXW has no early assignment (European). [DOC]
19. `remove_option_contract` and `remove_security` liquidate and cancel. [DOC]
20. Combo orders: at least one long and one short leg; legs on unique contracts; the order may convert to market-on-open in the last minute of the session. [DOC]
21. Algorithm time is New York by default; SPX/SPXW exchange time is Chicago; data timestamps are in exchange time. Mixing naive `self.time` with `utc_time` causes a TypeError. [DOC]
22. Data availability: US Index Options (AlgoSeek) and the Option Universe start in January 2012. SPXW did not have daily expiries until 2022. [DOC dataset pages]
23. Warm-up: option indicators and volatility models need history. `self.set_warm_up(...)` and `self.is_warming_up` are documented, and AlgoSeek second resolution data is not available during warm-up. [DOC]
24. Asynchronous universe selection: no history requests, no portfolio/securities reads in the filter. [DOC]
25. Performance: SPXW with wide filters and minute data is heavy. Keep `strikes()` and `expiration()` small, subscribe only the contracts you trade, and prefer `option_chain()` daily data for GEX. [DOC/SRC comment]

---

## 11. Quick copy-paste skeleton: SPXW 0DTE short straddle held to cash settlement

Composed from documented calls (section references in brackets). Not executed or backtested here. The tutor should tell the student to run a short backtest and read the order list before trusting it.

```python
from AlgorithmImports import *

class SpxwZeroDteShortStraddle(QCAlgorithm):
    def initialize(self) -> None:
        self.set_start_date(2023, 1, 3)               # SPXW daily expiries exist from 2022 [1.2]
        self.set_end_date(2023, 12, 29)
        self.set_cash(1_000_000)
        self.settings.seed_initial_prices = True       # [1.4]
        self.universe_settings.asynchronous = True     # [2.6]

        self._spx = self.add_index("SPX").symbol       # [1.2]
        option = self.add_index_option(self._spx, "SPXW")
        option.set_filter(lambda u: u.expiration(0, 0).strikes(-20, 20))   # [2.5]
        self._canonical = option.symbol
        self._traded_date = None

        # 10:00 in the algorithm time zone (New York by default) [8.2]
        self.schedule.on(self.date_rules.every_day(self._spx),
                         self.time_rules.at(10, 0),
                         self._enter)

    def _enter(self) -> None:
        if self._traded_date == self.time.date():
            return
        chain = self.current_slice.option_chains.get(self._canonical)   # [3.1], [8.2]
        if not chain:
            return
        spot = chain.underlying.price
        today = [x for x in chain if x.expiry.date() == self.time.date()]
        if not today:
            return
        strike = min(today, key=lambda x: abs(x.strike - spot)).strike
        expiry = today[0].expiry
        # Short straddle = buy the "short_straddle" strategy [5.3]
        self.buy(OptionStrategies.short_straddle(self._canonical, strike, expiry), 1)
        self._traded_date = self.time.date()
        # No exit order: SPXW is cash-settled at expiry [6.2]

    def on_order_event(self, order_event: OrderEvent) -> None:
        if order_event.status == OrderStatus.FILLED:
            self.log(f"{self.time} {order_event.symbol} {order_event.quantity} @ {order_event.fill_price} assignment={order_event.is_assignment}")
```
Checks the student must run: (a) print `len(chain)` and the expiry dates at 10:00; (b) confirm both legs fill in the order log; (c) confirm the settlement events appear on expiry day; (d) check cash change equals intrinsic value x 100.

## 12. GEX data pull (daily chain) skeleton

```python
def _daily_gex_inputs(self) -> None:
    # all listed SPXW contracts with daily OI and Greeks (previous-day values) [3.2]
    df = self.option_chain(self._canonical, flatten=True).data_frame
    # Verified columns in docs: expiry, strike, right, delta, openinterest, underlyinglastprice.
    # Print df.columns and look for gamma; column name UNVERIFIED.
    self.log(str(list(df.columns)))
```
Object form (names verified in docs): `for c in self.option_chain(self._canonical, flatten=True): c.greeks.gamma, c.open_interest, c.strike, c.expiry, c.symbol` [OptionUniverse members: `close`, `open_interest`, `greeks.delta`, `implied_volatility` shown in docs; `greeks.gamma` follows the same `Greeks` object].
Run this once per day before the open (schedule `time_rules.at(9, 0)`), and for every chain request set `flatten=True` only when you need the DataFrame (flatten adds cost).

---

## 13. URLs read

Docs (official, markdown pages fetched):
- https://www.quantconnect.com/docs/v2/writing-algorithms/universes/equity-options.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/universes/index-options.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/universes/settings.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/requesting-data.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/requesting-data/universes.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/requesting-data/individual-contracts.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/handling-data.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/market-hours.md (interactive page, no text)
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/greeks-and-implied-volatility.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/greeks-and-implied-volatility/key-concepts.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/equity-options/greeks-and-implied-volatility/indicators.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/requesting-data.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/requesting-data/universes.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/requesting-data/individual-contracts.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/handling-data.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/market-hours.md (interactive page, no text)
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/greeks-and-implied-volatility.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/greeks-and-implied-volatility/key-concepts.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index-options/greeks-and-implied-volatility/indicators.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/securities/asset-classes/index/requesting-data.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies/short-straddle.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies/short-strangle.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies/long-strangle.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies/long-iron-condor.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies/short-iron-condor.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/option-strategies/covered-call.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/order-types/combo-market-orders.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/order-types/option-exercise-orders.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/trading-and-orders/order-events.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/options-models/pricing.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/options-models/assignment.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/options-models/exercise.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/options-models/volatility/key-concepts.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/options-models/volatility/supported-models.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/buying-power.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/trade-fills/supported-models.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/trade-fills/supported-models/immediate-model.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/trade-fills/key-concepts.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/transaction-fees/supported-models.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/reality-modeling/brokerages/supported-models/interactive-brokers.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/key-concepts/time-modeling/time-zones.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/scheduled-events.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/initialization.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/indicators/supported-indicators/implied-volatility.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/datasets/quantconnect/us-index-option-universe.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/datasets/quantconnect/us-equity-option-universe.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/datasets/algoseek/us-index-options.md
- https://www.quantconnect.com/docs/v2/writing-algorithms/datasets/algoseek/us-equity-options.md
- https://www.quantconnect.com/llms.txt (page index)

LEAN GitHub (raw source, master):
- Common/Securities/Option/OptionStrategies.cs, OptionFilterUniverse.cs, ContractSecurityFilterUniverse.cs, OptionMarginModel.cs, OptionPortfolioModel.cs, Option.cs
- Common/Data/Market/OptionContract.cs, OptionChain.cs, BaseChain.cs; Common/Data/UniverseSelection/OptionUniverse.cs
- Algorithm/QCAlgorithm.cs (method `OptionChain`)
- Data/market-hours/market-hours-database.json
- Algorithm.Python/BasicTemplateSPXWeeklyIndexOptionsAlgorithm.py, BasicTemplateIndexOptionsAlgorithm.py, IndexOptionShortCallITMExpiryRegressionAlgorithm.py, OptionChainIncludeWeeklysByDefaultRegressionAlgorithm.py, OptionUniverseFilterGreeksRegressionAlgorithm.py, LongAndShortStraddleStrategiesAlgorithm.py

## 14. Open items to test before relying on them (UNVERIFIED list)
1. Exact column names of the flattened daily chain DataFrame other than `expiry, strike, right, delta, openinterest, underlyinglastprice` (gamma, impliedvolatility, close).
2. Whether `option_chain(spx_symbol)` returns SPX standard or all SPX-family contracts; always pass the SPXW canonical symbol.
3. IV and theta units in the Greeks filters (fraction vs percent; per day vs per year).
4. Exact LEAN settlement timing and settlement price of SPXW held to expiry; behavior on early-close days.
5. Margin of a short straddle as a position group; whether `OptionMarginModel` or the strategy group model prices it.
6. `TimeZones.NEW_YORK` constant name (documented examples show `TimeZones.CHICAGO` and `TimeZones.UTC`).
7. Whether `expiration(0,0).straddle(0)` returns the same-day ATM straddle.
8. SPX contract multiplier value in LEAN's symbol properties (expected 100).
9. Dependability of the docs index-option pricing statement (Black-Scholes) versus the dataset page (forward tree).

---

# Part 3. Research notebooks (QuantBook)


Source: official QuantConnect docs, fetched as raw .md on 2026-12-15 (docs pages show "modified 2026-12-15"). Python PEP8 (snake_case) API only.
Labels: VERIFIED = stated or shown in a docs page. ADAPTED = assembled from documented pieces, not shown as one example in the docs and not executed. UNVERIFIED = not found in the docs.
All URLs below are under https://www.quantconnect.com/docs/v2/ unless stated otherwise.

---------------------------------------------------------------------
## 0. Read this first: five facts that change what the tutor may write
---------------------------------------------------------------------

1. DATA MUST STAY IN THE CLOUD (Terms of Service 2.6, docs "Data Use"). The docs list, as "exporting": writing prices, quotes, or other dataset values to logs, notebook output, charts, downloads, and "values from which someone can reconstruct or approximate them". Project files and research notebooks "are for code. You can't save dataset values to them." QuantConnect says it monitors this and can terminate accounts. The docs' own examples do call `display(history_df)`, so the line is not crisp. Safe rule for the tutor: print counts, shapes, min/max dates, NaN counts and assertions; plot series; do not print or paste raw price, quote, IV, or Greek tables. A GEX index computed from the chain is a derived aggregate; whether it counts as "approximating" the data is UNVERIFIED, so tell the student to plot it in the cloud and not to export the series.
   URL: cloud-platform/security-and-ip.md#08-Data-Use (section "Data Use", "What Counts as Exporting", "Good Practices")
2. FREE TIER HAS NO OBJECT STORE. "The Object Store is available to paid organizations. In Free organizations, algorithms that try to save data log 'The current user does not have permission to write to the organization Object Store'." Paid orgs get 50 MB. Downloading Object Store files is Institution-tier only, even for paid orgs.
   URL: cloud-platform/organizations/object-store.md
3. The Lean CLI needs a paid organization ("To use the CLI, you must be a member in an organization on a paid tier"). So `lean cloud pull` is not a free-tier route to get the .ipynb out.
   URL: lean-cli/initialization/authentication.md
4. Free-tier project files are limited to 25 files and 32 KB per file. Whether notebook cell outputs count toward the 32 KB is UNVERIFIED. The MCP docs say the whole notebook "(outputs excluded)" is limited to the plan's file size limit, which suggests outputs are excluded. Keep cells small.
   URL: cloud-platform/projects/files.md#10-Quotas ; ai-assistance/mcp-server/key-concepts.md (Research tools)
5. There is no `qb.indicator(...)` method in the research docs. The documented method is `qb.indicator_history(...)`.

---------------------------------------------------------------------
## 1. QuantBook basics
---------------------------------------------------------------------

### Rules
- `QuantBook` is a wrapper on `QCAlgorithm`, so it has `add_equity`, `add_index`, `add_option`, `add_index_option`, `history`, `indicator_history` and so on. Event handlers (`on_data`, universe selection) do not run in research.
- `QuantBook`, `Resolution`, `TradeBar`, `QuoteBar`, `OptionUniverse`, `Symbol`, `Market`, `OptionRight`, `datetime`, `timedelta`, `pd` and `plt` are used in the docs' notebook examples with no import. If a notebook shows `NameError: name 'QuantBook' is not defined`, the kernel has not connected yet: wait until the kernel button changes from "base (Python x.x.x)" to "Foundation-Py-Default" (up to one minute).
- Default start date is today. `set_start_date` sets the latest date of data you get from history requests; `set_end_date` must be after the start date.
- Default notebook time zone is Eastern Time (ET). `set_time_zone` takes an IANA string or a NodaTime zone.
- Default resolution of a subscription is MINUTE. Each subscription costs about 5 MB of RAM; there is no official limit on subscriptions.
- Every history request needs a subscription first (add_* call), except for universe/chain calls on canonical option symbols that you create via `add_option`/`add_index_option`.
- Index options: pass the index Symbol, and a target ticker string ("SPXW") for the non-standard (weekly) contracts. Supported target tickers for SPX: none (standard monthly SPX) and "SPXW" (weeklies, tradable on expiry day).
- Index resolution must be less than or equal to the index-option resolution (index minute -> option minute/hour/daily).
- In a backtest, replace `QuantBook()` with `self`; the method names are the same.

### Code (VERIFIED unless marked)
```python
# Create a QuantBook
qb = QuantBook()

# Set the dates (latest date of data returned by history requests)
qb.set_start_date(2022, 1, 1)
qb.set_end_date(2022, 8, 15)

# Subscribe to assets
spy = qb.add_equity("SPY").symbol                      # minute bars by default
spy_raw = qb.add_equity("SPY", data_normalization_mode=DataNormalizationMode.RAW).symbol
spx = qb.add_index("SPX").symbol
vix = qb.add_index("VIX").symbol
index_symbol = qb.add_index("SPX", Resolution.MINUTE).symbol

# Index option universes
spx_option = qb.add_index_option(index_symbol)           # standard SPX
spxw_option = qb.add_index_option(index_symbol, "SPXW")  # weeklies (target ticker as 2nd argument)
# Docs (equivalent form used in the Index Options Universes examples):
option = qb.add_option(index_symbol, "SPXW")
option.set_filter(lambda u: u.include_weeklys())

# Equity option universe
equity_symbol = qb.add_equity("SPY", data_normalization_mode=DataNormalizationMode.RAW).symbol
spy_option = qb.add_option(equity_symbol)

# Time zone
qb.set_time_zone("Europe/London")
qb.set_time_zone(TimeZones.CHICAGO)
```
The `add_index_option(index_symbol, "SPXW")` form with a positional target ticker is shown in the docs for "VIXW" (`qb.add_index_option(index_symbol, "VIXW")`) and for "SPXW" in the universes page (`self.add_index_option(index.symbol, 'SPXW')` in writing-algorithms/universes/index-options.md). Both `qb.add_option(index_symbol, "SPXW")` and `qb.add_index_option(index_symbol, "SPXW")` appear in the docs.

### Default contract filter (VERIFIED)
Standard and weeklys, within 1 strike of the underlying price, expiring within 35 days. Change it with:
```python
# strike within 1 level, expiry within 90 days
option.set_filter(-1, 1, 0, 90)
```

### Time zones (VERIFIED)
- `datetime` arguments of a defined-period history request are interpreted in the notebook time zone.
- A history DataFrame has timestamps in the exchange time zone (New York for all assets here).
- Lists of `TradeBar`/`QuoteBar`/`Slice`: the object's `time` is in notebook time; `end_time` is in exchange time. `end_time` is the end of the bar and when the data is available. For daily US equity data, this makes bars appear on Saturday and skip Monday.
- Keep the notebook in the default ET for SPY/SPX work so that "10:00" means 10:00 New York.

URLs: research-environment/initialization.md ; research-environment/key-concepts/research-engine.md ; research-environment/datasets/key-concepts.md#Time-Index ; writing-algorithms/universes/index-options.md ; research-environment/datasets/index-options/universes.md

---------------------------------------------------------------------
## 2. History requests
---------------------------------------------------------------------

### Rules
- Three ways to ask for time: trailing bar count (int), trailing period (`timedelta`, calendar days), or a defined period (`start`, `end` datetimes). Data comes back oldest to newest.
- Trailing `timedelta` requests are relative to "now" in notebook time (which is `qb.time`, the set start date if you set one).
- Resolution default: the resolution of the matching subscription; if there is no matching subscription, MINUTE.
- No type argument -> DataFrame with all columns available for that resolution. `TradeBar` as first argument -> OHLCV only. `QuoteBar` as first argument -> bid/ask OHLC plus mean OHLC columns.
- `qb.history[TradeBar](...)` / `[QuoteBar]` return lists of objects, not DataFrames. Ask for the type you need; building DataFrames costs compute.
- DataFrame index is multi-level: level 0 is the Symbol, level 1 is the bar `end_time`. Select one asset with `df.loc[symbol]`; pivot closes with `df['close'].unstack(level=0)`.
- Universe-type history (for example OptionUniverse) returns a Series of lists by default; pass `flatten=True` to get one row per contract. For `flatten=True` universe DataFrames the docs' table shows the order `time, symbol`.
- Daily and hourly equity bars exist as TradeBar only (no QuoteBar). Minute and second equity bars exist as TradeBar and QuoteBar. Indices have TradeBar only ("indices don't have quote data"); SPX/NDX/VIX also have second resolution.
- Extended hours: subscriptions cover regular hours only by default. Extended-hours bars only exist for minute, second, or tick subscriptions; daily/hourly bars reflect regular hours. Set it on `add_equity(..., extended_market_hours=True)` or per request with `extended_market_hours=True`.
- Extra history arguments: `fill_forward`, `extended_market_hours`, `data_mapping_mode`, `data_normalization_mode`, `contract_depth_offset`. Omitted values come from the subscription.
- SPY is split/dividend adjusted by default (docs: "By default, LEAN adjusts US Equity data for splits and dividends to produce a smooth price curve"). Use `RAW` when you compare against option strikes. The mode does not affect index, index option, or equity option history.
- Look-ahead bias: in research all data is available; nothing prevents it. The tutor must avoid using the same bar's close to trade at that close.
- `qb.history(...)` on an empty result returns an empty DataFrame; slicing a column of it raises. Check `df.empty` first.

### Code (VERIFIED)
```python
qb = QuantBook()
spy = qb.add_equity("SPY", Resolution.DAILY).symbol
spx = qb.add_index("SPX").symbol
vix = qb.add_index("VIX").symbol

# Trailing bars
df = qb.history(spy, 10)
df_trade = qb.history(TradeBar, spy, 10)
df_quote = qb.history(QuoteBar, spy, 10)          # minute subscription needed for quotes

# Trailing period
df = qb.history(spy, timedelta(days=3))

# Defined period, with and without explicit resolution
start_time = datetime(2021, 1, 1)
end_time = datetime(2021, 2, 1)
df = qb.history(spy, start_time, end_time)
df = qb.history(TradeBar, spy, start_time, end_time, Resolution.DAILY)
df = qb.history(QuoteBar, spy, start_time, end_time, Resolution.MINUTE)

# Several symbols; select and pivot
all_history_df = qb.history([spx, vix], datetime(2021, 11, 24), datetime(2021, 12, 8), Resolution.DAILY)
all_history_df.loc[spx]['close']
all_history_df['close'].unstack(level=0)

# Objects instead of DataFrames
trade_bars = qb.history[TradeBar](spy, start_time, end_time, Resolution.DAILY)
quote_bars = qb.history[QuoteBar](spy, start_time, end_time, Resolution.MINUTE)

# Extra arguments (per-request override)
history = qb.history(
    qb.securities.keys(), qb.time - timedelta(days=10), qb.time,
    extended_market_hours=False, fill_forward=False
)

# Raw prices (e.g. to compare with option strikes)
history = qb.history(spy, start_time, end_time, Resolution.MINUTE,
                     data_normalization_mode=DataNormalizationMode.RAW)   # ADAPTED from docs' dataNormalizationMode example
```

### SPY daily and minute (ADAPTED from the docs patterns above)
```python
qb = QuantBook()
spy = qb.add_equity("SPY", Resolution.MINUTE).symbol
daily = qb.history(TradeBar, spy, datetime(2018, 1, 1), datetime(2025, 12, 31), Resolution.DAILY)
minute_one_day = qb.history(TradeBar, spy, datetime(2024, 1, 4), datetime(2024, 1, 5), Resolution.MINUTE)
```

### VIX history (VERIFIED forms)
```python
vix = qb.add_index("VIX", Resolution.DAILY).symbol           # cash index from the US Indices dataset
vix_df = qb.history(vix, datetime(2018, 1, 1), datetime(2025, 12, 31), Resolution.DAILY)
```
The key-concepts page also shows the CBOE alternative-data form `qb.add_data(CBOE, "VIX", Resolution.DAILY).symbol` with `qb.history[CBOE](...)`. For a plain VIX level, `add_index("VIX")` is the documented index route.

### Resampling minute bars to 5 minutes (VERIFIED)
```python
history.reset_index(level=0, drop=True, inplace=True)   # drop Symbol level
close_5min_ohlc = history["close"].resample("5T").ohlc()
```
(The docs use the offset alias "5T"; newer pandas prefers "5min". UNVERIFIED which pandas version the node runs.)

### Dataset coverage (VERIFIED)
- US Equities (AlgoSeek): from January 1998; tick, second, minute, hour, daily; New York.
- US Indices (SPX, VIX, NDX, ...): from January 1998; second for SPX/NDX/VIX, minute, hour, daily.

URLs: research-environment/datasets/key-concepts.md ; research-environment/datasets/us-equity.md ; research-environment/datasets/indices.md ; writing-algorithms/historical-data/history-requests.md ; writing-algorithms/historical-data/history-responses.md ; writing-algorithms/datasets/algoseek/us-equities.md ; writing-algorithms/datasets/quantconnect/cash-indices.md

---------------------------------------------------------------------
## 3. Option data in research
---------------------------------------------------------------------

Two different calls give two different kinds of data. Keep them apart.

| Need | Call | Returns | Greeks / IV |
|---|---|---|---|
| Prices and volume of contracts that pass the universe filter | `qb.option_history(underlying_symbol, start, end, resolution, fill_forward, extended_market_hours)` | `OptionHistory`; `.data_frame`, `.get_expiry_dates()`, `.get_strikes()` | No |
| Whole daily chain with price, volume, open interest, IV, Greeks | `qb.history(option.symbol, start, end, flatten=True)` or `qb.history[OptionUniverse](option.symbol, start, end)` | one row/object per contract per day (all tradable contracts, not only the filtered ones) | Yes |
| One contract: trade, quote, open interest bars | `qb.history(TradeBar/QuoteBar/OpenInterest, contract_symbol, ...)` | bars | No (compute with indicators) |
| Contracts tradable on one date | `qb.option_chain(canonical_symbol, flatten=True).data_frame` | `OptionChain` as DataFrame | has `delta`, `openinterest`, `expiry`, `right`, `strike`, `underlyinglastprice` columns (as used in docs filters) |

### Rules
- `option_history` is filtered by the universe filter (default: within 1 strike, expiry within 35 days; standard plus weeklies). Widen it with `option.set_filter(...)` BEFORE the call if you need more strikes.
- The OptionUniverse history (`qb.history(option.symbol, ...)`) is the dataset "US Index Option Universe" / "US Equity Option Universe": daily frequency, start January 2012, "does not contain market data" beyond the daily summary fields; Greeks and IV come from QuantConnect's forward-tree model using closing prices and are "the same values you can get from daily indicators with mirror Options".
- The docs say the universe history returns the entire chain "for each trading day"; both the index and the equity page use dates in the form `datetime(2024, 1, 1)` to `datetime(2024, 1, 5)`.
- `OptionUniverse` object properties (VERIFIED from the type inspector): `symbol`, `id` (has `.date` expiry, `.strike_price`, `.option_right`), `price`, `value`, `open`, `high`, `low`, `close`, `volume`, `open_interest`, `implied_volatility`, `greeks`, `underlying`, `end_time`, `time`, `data_type`, `is_fill_forward`.
- `greeks` object properties (VERIFIED): `delta`, `gamma`, `vega`, `theta`, `rho`, `lambda_`, `theta_per_day`.
- Flattened DataFrame column names: the docs' examples show `impliedvolatility`, `delta`, `openinterest`, `underlying` (an object with `.price`), and the index holds contract Symbols (with `.id.date`, `.id.strike_price`, `.id.option_right`). The column names for `gamma`, `vega`, `theta`, `rho`, `open`, `high`, `low`, `close`, `volume` are UNVERIFIED as DataFrame columns; the tutor must print `history_df.columns` once (count only, no values) before relying on them.
- Multi-index of the flattened frame: the docs call `.droplevel([0])` and then iterate the index as Symbols, so after dropping level 0 the index is the contract Symbol. Treat level 0 as the time level; exact level names are UNVERIFIED.
- `option_chain` returns the contracts tradable on `qb`'s start date: call `qb.set_start_date(...)` to the analysis date first.
- For SPX use the canonical symbol for "?SPX"; for weeklies use "SPXW" and "?SPXW". Both forms are in the docs (see section 4).
- Open interest for one contract exists only a few times per day: add the contract with `fill_forward=False` when you want open interest history.
- For long ranges, loop day by day or month by month. The docs give no explicit memory limit for universe history. Best practice assembled from documented facts (ADAPTED): the node has 4 GB or less on the free tier (UNVERIFIED for the free node, see section 7), each SPX/SPXW day has thousands of contracts, so request a short window, reduce columns, aggregate to one GEX number per day, keep only that, and delete the big frame. 2018-2025 is about 1,950 trading days.

### Code: daily chain with Greeks, IV, open interest (VERIFIED)
```python
qb = QuantBook()
index_symbol = qb.add_index("SPX").symbol
option = qb.add_index_option(index_symbol, "SPXW")          # or qb.add_option(index_symbol, "SPXW")

# DataFrame format
history_df = qb.history(option.symbol, datetime(2024, 1, 1), datetime(2024, 1, 5), flatten=True)

# OptionUniverse objects
history = qb.history[OptionUniverse](option.symbol, datetime(2024, 1, 1), datetime(2024, 1, 5))
for chain in history:
    end_time = chain.end_time
    filtered_chain = [contract for contract in chain if contract.greeks.delta > 0.3]
    for contract in filtered_chain:
        price = contract.price
        iv = contract.implied_volatility
```

### Code: implied volatility curve (VERBATIM from docs, SPXW)
```python
qb = QuantBook()
date = datetime(2024, 1, 4)
index_symbol = qb.add_index("SPX").symbol
option = qb.add_option(index_symbol, "SPXW")
option.set_filter(lambda u: u.include_weeklys())

history_df = qb.history(option.symbol, date-timedelta(1), date, flatten=True).droplevel([0])

# Include only the closest expiring calls.
expiry = min(x.id.date for x in history_df.index)
history_df = history_df.loc[(x for x in history_df.index if x.id.date == expiry and x.id.option_right == OptionRight.CALL)]
strikes = [x.id.strike_price for x in history_df.index]

history_df.index = strikes
history_df[["impliedvolatility"]].plot(title="IV Curve", xlabel="strike", ylabel="implied volatility")
```

### Code: filtered price history with option_history (VERIFIED)
```python
qb = QuantBook()
index_symbol = qb.add_index("SPX", Resolution.MINUTE).symbol
option = qb.add_index_option(index_symbol)
option.set_filter(-1, 1, 0, 90)
option_history = qb.option_history(
    index_symbol, datetime(2024, 1, 1), datetime(2024, 1, 5), Resolution.MINUTE,
    fill_forward=False, extended_market_hours=False
)
df = option_history.data_frame          # trade and quote info of each contract and the underlying
expiries = option_history.get_expiry_dates()
strikes = option_history.get_strikes()
```
Equity version (SPY): same call with `equity_symbol` as first argument after `option = qb.add_option(equity_symbol)`.

### Code: GEX skeleton from the daily chain (ADAPTED, NOT RUN)
Uses only documented fields (`open_interest`, `greeks.gamma`, `underlying.price`, `id.option_right`). Dealer-sign convention (calls +, puts -) and the 100 multiplier are modelling choices, not from the docs. Note the OptionUniverse `greeks.gamma` is the model gamma per contract; confirm the unit in the first run.
```python
def daily_gex(chain):
    spot = chain.underlying.price if chain.underlying is not None else None
    total = 0.0
    for c in chain:
        sign = 1 if c.id.option_right == OptionRight.CALL else -1
        total += sign * c.greeks.gamma * c.open_interest * 100 * (spot ** 2) * 0.01
    return total

rows = []
day = datetime(2024, 1, 2)
end = datetime(2024, 1, 31)
for chain in qb.history[OptionUniverse](option.symbol, day, end):
    rows.append((chain.end_time, daily_gex(chain)))
gex = pd.DataFrame(rows, columns=["time", "gex"]).set_index("time")
```
(`chain.underlying` on the chain object is UNVERIFIED; the verified route is the per-contract `contract.underlying` or the flattened `underlying` column, whose `.price` the docs use.)

### Code: one contract's trade, quote, open interest history (VERIFIED)
```python
qb = QuantBook()
underlying_symbol = qb.add_index("SPX", Resolution.MINUTE).symbol
qb.set_start_date(2024, 1, 1)

# Option A: standard contracts. Option B: weeklies (SPXW)
chain = qb.option_chain(
    Symbol.create_canonical_option(underlying_symbol, Market.USA, "?SPX"), flatten=True
).data_frame
#chain = qb.option_chain(
#    Symbol.create_canonical_option(underlying_symbol, "SPXW", Market.USA, "?SPXW"), flatten=True
#).data_frame

expiry = chain.expiry.min()
contract_symbol = chain[
    (chain.expiry == expiry) &
    (chain.right == OptionRight.CALL) &
    (chain.delta > 0.3) &
    (chain.delta < 0.7)
].sort_values('openinterest').index[-1]

option_contract = qb.add_index_option_contract(contract_symbol, fill_forward=False)

history_df = qb.history(TradeBar, contract_symbol, timedelta(3))
history_df = qb.history(QuoteBar, contract_symbol, timedelta(3))
history_df = qb.history(OpenInterest, contract_symbol, timedelta(3))
# object forms
history = qb.history[TradeBar](contract_symbol, timedelta(3))
history = qb.history[QuoteBar](contract_symbol, timedelta(3))
history = qb.history[OpenInterest](contract_symbol, timedelta(3))
```
Equity (SPY) equivalent: `chain = qb.option_chain(underlying_symbol, flatten=True)`, then `chain = chain.data_frame`, `qb.add_option_contract(contract_symbol, fill_forward=False)`.

### TradeBar vs QuoteBar for options (VERIFIED)
- `TradeBar`: open, high, low, close, volume of trades.
- `QuoteBar`: NBBO bid and ask OHLC. Its `open/high/low/close` are the MEAN of bid and ask; if one side is empty, they copy the other side. Bid/ask columns are separate (`bidclose`, `askclose`, and so on, as in the equity DataFrame header: `askclose, askhigh, asklow, askopen, asksize, bidclose, bidhigh, bidlow, bidopen, bidsize, close, high, low, open, volume`).
- For a straddle price, use `QuoteBar` mid (`close`) or bid/ask depending on the fill assumption.

### Greeks and IV for a single contract (VERIFIED, from the individual-contracts page)
Create the mirror contract (opposite right), set models, call `indicator_history`:
```python
mirror_contract_symbol = Symbol.create_option(
    option_contract.underlying.symbol, contract_symbol.id.symbol, contract_symbol.id.market,
    option_contract.style,
    OptionRight.CALL if option_contract.right == OptionRight.PUT else OptionRight.PUT,
    option_contract.strike_price,
    option_contract.expiry
)
risk_free_rate_model = qb.risk_free_interest_rate_model
dividend_yield_model = DividendYieldProvider(underlying_symbol)
option_model = OptionPricingModelType.FORWARD_TREE

def greeks_and_iv(contracts, period, risk_free_rate_model, dividend_yield_model, option_model):
    call, put = sorted(contracts, key=lambda s: s.id.option_right)
    def get_values(indicator_class, contract, mirror_contract):
        return qb.indicator_history(
            indicator_class(contract, risk_free_rate_model, dividend_yield_model, mirror_contract, option_model),
            [contract, mirror_contract, contract.underlying],
            period
        ).data_frame.current
    return pd.DataFrame({
        'iv_call': get_values(ImpliedVolatility, call, put),
        'iv_put': get_values(ImpliedVolatility, put, call),
        'delta_call': get_values(Delta, call, put),
        'gamma_call': get_values(Gamma, call, put),
        'vega_call': get_values(Vega, call, put),
        'theta_call': get_values(Theta, call, put),
        'rho_call': get_values(Rho, call, put),
    })

greeks_and_iv([contract_symbol, mirror_contract_symbol], 15, risk_free_rate_model, dividend_yield_model, option_model)
```
The result can contain NaN where contract or underlying data is missing. QuantConnect says the Forward Tree model was best in its research.

### Plotting an option contract (VERIFIED, abbreviated)
```python
import plotly.graph_objects as go
history = qb.history(contract_symbol, timedelta(3))
go.Figure(
    data=go.Candlestick(x=history.index.levels[4], open=history['open'], high=history['high'],
                        low=history['low'], close=history['close']),
    layout=go.Layout(title=go.layout.Title(text=f'{contract_symbol.value} OHLC'),
                     xaxis_title='Date', yaxis_title='Price', xaxis_rangeslider_visible=False)
).show()
```
(An option contract DataFrame has a 5-level index; the time level is `levels[4]`.)

URLs: research-environment/datasets/index-options/universes.md ; research-environment/datasets/index-options/individual-contracts.md ; research-environment/datasets/equity-options/universes.md ; research-environment/datasets/equity-options/individual-contracts.md ; writing-algorithms/datasets/quantconnect/us-index-option-universe.md ; writing-algorithms/datasets/quantconnect/us-equity-option-universe.md ; type inspector: https://www.quantconnect.com/services/inspector?type=T:QuantConnect.Data.UniverseSelection.OptionUniverse&language=python and ...T:QuantConnect.Data.Market.Greeks...

---------------------------------------------------------------------
## 4. Index options specifics: SPX vs SPXW
---------------------------------------------------------------------

### Rules (VERIFIED)
- Supported underlying indices with options (Supported Assets table): SPX, VIX, NDX, RUT; target tickers include SPXW, VIXW, NDXP, NQX, RUTW. For SPX: standard monthly contracts (no target ticker) and SPXW weeklies (target ticker "SPXW"), which are tradable on expiry day (0DTE).
- Dataset start: US Index Options (AlgoSeek, prices/quotes/volume/open interest) January 2012, minute, hourly, daily, regular market hours only. US Index Option Universe (QuantConnect, daily IV and Greeks) January 2012, daily.
- SPXW did not have 0DTE every day before 2022. Before 2021 SPX standard contracts had limited expiries (within 4 months; September within 14 months; Jan/Mar/Jun within 2 years; December within 3 years). The docs cite Cboe: SPXW weeklies now expire five days a week (May 2022 source). So a 2018-2025 GEX or a 0DTE study must handle days with no 0DTE.
- Resolutions for index option contracts: TICK not supported; SECOND live trading only; MINUTE, HOUR, DAILY supported for TradeBar and QuoteBar; trade and quote ticks not supported at any resolution.
- Only market: `Market.USA`. Data normalization has no effect.
- SPX itself: second resolution for SPX/NDX/VIX; minute, hour, daily for others; TradeBar only (no QuoteBar).
- The "one year of minute history" limit in the live data provider page applies to the live data provider's warm-up/history description (cloud-platform/datasets/quantconnect/us-index-options.md), not to the historical research dataset; whether it affects minute SPXW history older than one year in research is UNVERIFIED. The AlgoSeek dataset page says minute data starts January 2012.
- Index-option history returned for index options uses the underlying `Index` symbol; the target ticker (SPXW) identifies the contract family. Example symbol `contract_symbol.id.symbol` yields the option ticker.

### SPXW 0DTE straddle at 10:00 (ADAPTED, NOT RUN)
Built from documented calls only: `set_start_date`, `option_chain` with canonical SPXW symbol, `add_index_option_contract`, `qb.history(QuoteBar, ...)`.
```python
qb = QuantBook()
spx = qb.add_index("SPX", Resolution.MINUTE).symbol
day = datetime(2024, 1, 4)
qb.set_start_date(day.year, day.month, day.day)             # analysis date; chain = contracts tradable that day

chain = qb.option_chain(
    Symbol.create_canonical_option(spx, "SPXW", Market.USA, "?SPXW"), flatten=True
).data_frame

zero_dte = chain[chain.expiry.dt.date == day.date()]          # chain.expiry is a datetime column in the docs' filters (UNVERIFIED dtype)
spot_at_10 = qb.history(TradeBar, spx, datetime(2024, 1, 4, 10, 0), datetime(2024, 1, 4, 10, 1), Resolution.MINUTE)
# pick strike nearest to spot, then the call and put at that strike
```
Then:
```python
call_symbol = ...   # chosen from zero_dte (right == OptionRight.CALL)
put_symbol = ...    # chosen from zero_dte (right == OptionRight.PUT)
qb.add_index_option_contract(call_symbol, fill_forward=False)
qb.add_index_option_contract(put_symbol, fill_forward=False)
quotes = qb.history(QuoteBar, [call_symbol, put_symbol],
                    datetime(2024, 1, 4, 9, 30), datetime(2024, 1, 4, 16, 0), Resolution.MINUTE)
```
Open questions the tutor must handle at run time: whether the 10:00 bar's label is the start or the end of the minute (docs: DataFrame time is bar `end_time`, so the bar ending 10:00 covers 09:59-10:00); empty frames on days with no 0DTE.

URLs: writing-algorithms/datasets/quantconnect/us-index-option-universe.md ; writing-algorithms/datasets/algoseek/us-index-options.md ; research-environment/datasets/index-options/key-concepts.md

---------------------------------------------------------------------
## 5. Indicators in research
---------------------------------------------------------------------

### Rules (VERIFIED)
- There is no `qb.indicator`. Use `qb.indicator_history(indicator, symbol, periods_or_range, resolution).data_frame`.
- For data-point indicators the DataFrame has a date index and one column per indicator output (BollingerBands: `current`, `lowerband`, `middleband`, `upperband`, `bandwidth`, `percentb`, `standarddeviation`, `price`).
- Trade-bar indicators (those needing OHLCV, e.g. VWAP, ATR) use the same call; they need TradeBar data.
- Alternative manual route: create the indicator, set `window.size`, loop over `qb.history[TradeBar]` and `update`.
- Option Greeks/IV indicators (`ImpliedVolatility`, `Delta`, `Gamma`, `Vega`, `Theta`, `Rho`) work through `indicator_history` with a contract, its mirror and the underlying (section 3).

### Code (VERIFIED)
```python
qb = QuantBook()
symbol = qb.add_equity("SPY").symbol
bb_dataframe = qb.indicator_history(BollingerBands(20, 2), symbol, 50, Resolution.DAILY).data_frame
bb_dataframe[['price', 'lowerband', 'middleband', 'upperband']].plot()

# Quick mean-reversion check from the docs
bb_dataframe["position"] = bb_dataframe.apply(lambda x: 1 if x.price < x.lowerband else -1 if x.price > x.upperband else 0, axis=1)
bb_dataframe["return"] = bb_dataframe["price"].pct_change().shift(-1).fillna(0)
bb_dataframe["return"] = bb_dataframe["position"] * bb_dataframe["return"]
equity_curve = (bb_dataframe["return"] + 1).cumprod()
```

URLs: research-environment/indicators.md ; research-environment/indicators/data-point-indicators.md ; research-environment/indicators/trade-bar-indicators.md

---------------------------------------------------------------------
## 6. Object Store in research
---------------------------------------------------------------------

### Rules (VERIFIED)
- Organization-wide key-value store shared by backtests, research and live. Stores strings and bytes.
- Free organizations cannot write to it (see section 0). Paid organizations get 50 MB. `qb.object_store.max_size` and `max_files` return the quota.
- Cloud access needs "storage create" permission to save and "storage delete" to delete.
- Check `contains_key` before reading or deleting; deleting a missing key raises.
- The notebook caches reads and writes by key; call `qb.object_store.clear()` to see data written by another project under the same key.
- Downloading Object Store files from the cloud: Institution tier with a signed derived-data agreement only.
- `get_file_path(key)` adds the key if absent and returns a path usable by pandas `to_csv`, `to_parquet`, `to_pickle`.
- On the free tier the tutor must NOT instruct the student to save to the Object Store. UNVERIFIED alternatives for persisting small non-data results: notebook outputs, project files (32 KB limit, and the Data Use rules say not to store dataset values there), and runtime statistics/charts. A summary number (for example a count of days, a Sharpe ratio) is a result, not dataset data.

### Code (VERIFIED, paid tier)
```python
# strings and bytes
save_successful = qb.object_store.save(f"{qb.project_id}/string_key", "My string")
save_successful = qb.object_store.save_bytes(f"{qb.project_id}/bytes_key", str.encode("My String"))
if qb.object_store.contains_key(key):
    string_data = qb.object_store.read(f"{qb.project_id}/string_key")
    byte_data = qb.object_store.read_bytes(f"{qb.project_id}/bytes_key")
    qb.object_store.delete(key)

# DataFrame as parquet
file_path = qb.object_store.get_file_path("df_to_parquet")
df.to_parquet(file_path)
reread = pd.read_parquet(file_path)

# quota
max_size = qb.object_store.max_size
max_files = qb.object_store.max_files
```
Reading the same keys inside an algorithm uses `self.object_store.read(...)` (writing-algorithms/object-store.md, not fetched).

URLs: research-environment/object-store.md ; cloud-platform/object-store.md ; cloud-platform/organizations/object-store.md

---------------------------------------------------------------------
## 7. Research environment limits, notebooks, libraries
---------------------------------------------------------------------

### Nodes and memory (VERIFIED where stated)
- Each account starts with a personal Free organization with one free backtest node and one free research node, named R-MICRO. Its specification (cores, RAM) is NOT in the docs: UNVERIFIED. The paid research models are R1-4 (1 core, 4 GB), R2-8 (2 cores, 8 GB), R4-12 (4 cores, 12 GB), R8-16 (8 cores, 16 GB), R4-16-GPU. Treat the free node as 4 GB or less until QuantConnect says otherwise.
- Free backtest node is B-MICRO (2 cores, 8 GB): 20 s launch delay, 200 backtests a day (backtesting, not research).
- Each security subscription uses about 5 MB of RAM.
- Free tier: 1 research node, 1 coding session at a time (a single open project), 25 files and 32 KB per file per project, log quota 10 KB per backtest and 3 MB per day.
- Free tier data: all asset classes, minute to daily resolutions. Second and tick resolution need Quant Researcher or above.
- CPU nodes are "fair usage".
- Cell timeout: "There is a 15 minute timeout period before the cells becomes unresponsive. If this occurs, restart the notebook." Session end: stop the research node in the Resources panel (right menu, Resources icon, stop). If it hangs, stop the node and reopen the notebook.
- Concurrent editing of one notebook by two people is not supported.
- Reserved directory names: `.ipynb_checkpoints`, `.idea`, `.vscode`, `__pycache__`, `bin`, `obj`, `backtests`, `live`, `optimizations`, `storage`, `report`.

### Notebooks (VERIFIED)
- Python projects start with `main.py` and `research.ipynb`. Open it from Explorer > Workspace > `research.ipynb`. New notebook: New File icon, enter `name.ipynb`.
- Run cell: Shift+Enter. a / b: insert cell above / below. x, v, z: cut, paste, undo.
- Import project code into a notebook: `from helpers import add`; after edits use `importlib.reload(helpers)`.
- Supported file types in the IDE: `.cs`, `.ipynb`, `.py`, `.html`, `.css`.

### Getting the .ipynb to GitHub
- Official route: `lean cloud pull` (Lean CLI), which pulls `main.py` and `research.ipynb` files. Requires a paid organization. Source: lean-cli/projects/cloud-synchronization.md#02-Pulling-Cloud-Projects.
- Free-tier route (right-click download, copy/paste the code cells into a local file, or clone via the web IDE): NOT in the docs. UNVERIFIED. The tutor should say "copy the code cells; do not commit cell outputs".
- Before committing any notebook: strip outputs (`jupyter nbconvert --clear-output --inplace file.ipynb`, a standard Jupyter tool, not from QuantConnect docs) because the Data Use rules forbid dataset values in notebook output leaving the platform.
- "Your source code" is explicitly listed as something you can take out; dataset values are not.

### Libraries (VERIFIED partly)
- Environments are bundled sets: "Default" and "Foundation Frontier" (newest numpy, TensorFlow, river). Set it in the Project panel's "Python Foundation" field. The full package list is on an interactive HTML page that the .md export does not include: package list UNVERIFIED.
- Imports shown working in the research docs' examples: `pandas` (as `pd`), `numpy` (as `np`), `matplotlib.pyplot` (as `plt`), `mplfinance`, `plotly.graph_objects` as `go`, `plotly.express` as `px`, `seaborn`, `bokeh` (charting pages).
- New libraries take 2-4 weeks via a request; a student cannot `pip install` (UNVERIFIED: pip behaviour is not documented here).
- Rules for agents: do not read the file system with `os.walk`, `os.remove`, `os.mkdir`; do not run code from strings (`exec`, `eval`) or load code from the Object Store or internet; do not start processes; do not print environment variables or credentials. Use `QuantBook` methods for data and files.

URLs: cloud-platform/organizations/resources.md ; cloud-platform/research/getting-started.md ; cloud-platform/research/deployment.md ; cloud-platform/organizations/tier-features.md ; cloud-platform/projects/files.md ; cloud-platform/projects/code-sessions.md ; cloud-platform/projects/package-environments.md ; research-environment/key-concepts/research-engine.md ; lean-cli/projects/cloud-synchronization.md ; cloud-platform/security-and-ip.md

---------------------------------------------------------------------
## 8. QuantConnect AI documentation, Mia, MCP
---------------------------------------------------------------------

### Verified facts
- `llms.txt` exists: https://www.quantconnect.com/llms.txt (about 330 KB, 1,240 lines, a full index of every docs page). `llms-full.txt` does NOT exist (the URL returns an HTML 404 page).
- Every docs page is also served as Markdown by appending `.md`; add `?lang=csharp` for C#. Page front matter points back to llms.txt.
- Mia: QuantConnect's "agentic" coding agent (pair programmer). Docs: ai-assistance/predefined-agents/mia.md and ai-assistance/getting-started.md. It reads project context, docs, errors and logs, edits files, runs compile, backtests, notebook cells (`jupyter_create_cell`, `jupyter_execute_cell`, ...), paper trading, and uses the Object Store tools. Also answers on the community forum and Discord (`@Mia Alissi`, channel `#ask-mia`). Deployed from the Research Pipeline tab or an agent task. QuantConnect claims 75% working-code rate vs 25% for OpenAI o3 (their benchmark).
- Free-tier limits for agents: the free A-MICRO agent node has a weekly token allowance, one deployment at a time per user, and each conversation stops 10 minutes after it starts.
- MCP server: bridges an LLM to the QuantConnect API. Supported clients: Claude Code, Codex, Copilot, Cursor, Devin Desktop. Remote MCP server requires a paid agent node (A1-1 or larger); "The free A-MICRO agent node can't connect to the remote MCP server."
- MCP research tools: `jupyter_create_cell`, `jupyter_read_cell`, `jupyter_update_cell`, `jupyter_delete_cell`, `jupyter_execute_cell`, `jupyter_create_notebook`, `jupyter_read_notebook`, `jupyter_execute_notebook`, `jupyter_get_image`. Others on the docs page: `list_projects`, `create_project`, `read_file`, `create_file`, `edit_file`, `create_compile`, `create_backtest`, `read_backtest`, `object_store_set`. Mia's tool list additionally names `list_datasets`, `get_dataset_details`, `environment_library_support`.
- Bring your own key: paid agent nodes can use Anthropic, DeepSeek, Google, Groq, or OpenAI keys.
- The docs state the MCP/agent server is not a way to extract data: Data Use rules apply to agent actions ("You are responsible for every action that an AI agent or automated tool takes with your account").

URLs: https://www.quantconnect.com/llms.txt ; ai-assistance.md ; ai-assistance/getting-started.md ; ai-assistance/predefined-agents/mia.md ; ai-assistance/mcp-server.md ; ai-assistance/mcp-server/key-concepts.md ; ai-assistance/mcp-server/claude-code.md ; cloud-platform/organizations/resources.md#05-Agent-Nodes

---------------------------------------------------------------------
## 9. Documented pitfalls checklist for the tutor
---------------------------------------------------------------------

1. Empty DataFrame: `qb.history(...).close` raises if the request is empty. Always check `df.empty` first (docs "Common Errors"). Empty results also occur for dates before an asset's data starts, for illiquid contracts with no trades, for periods when the market was closed, and during known data issues.
2. `timedelta` requests are relative to notebook "now" (the QuantBook start date if set). A 5-minute timedelta request made when the market is closed returns an empty array.
3. Time zones: notebook default ET; DataFrame times are exchange time (bar end time); `datetime` arguments use notebook time zone. A daily bar for date D is stamped at 16:00 on D (examples show 16:00:00).
4. Trailing-count requests span multiple trading days in market hours; trailing-period and date-range requests are calendar based.
5. Fill forward: on by default for subscriptions; disable it with `fill_forward=False` for contracts used for open interest.
6. Greeks and IV come only from the daily OptionUniverse history (or from indicators); they are NOT in `option_history` or in contract TradeBar/QuoteBar history.
7. `option_history` returns only contracts passing the universe filter (default: 1 strike, 35 days). Use `qb.history(option.symbol, ...)` for the full chain.
8. `option_chain` depends on the QuantBook start date: set it first.
9. Equity prices are adjusted by default; option strikes are raw. Use `DataNormalizationMode.RAW` on SPY when comparing with strikes.
10. Memory: about 5 MB per subscription; full SPX/SPXW chains over years are large. Loop in small windows and keep only aggregates. Nothing in the docs gives a hard limit for history size: UNVERIFIED.
11. Minute option history: no doc gives timing numbers; the docs show only 3-5 day windows for minute `option_history`. Treat multi-month minute option pulls as slow and heavy: UNVERIFIED.
12. Session timeouts: 15-minute cell timeout; restart the notebook if cells become unresponsive.
13. `NameError: name 'QuantBook' is not defined`: kernel not connected yet.
14. Data Use: do not print or export raw dataset values (section 0).
15. Docs code quirks: the Object Store page's DataFrame example writes `qb.securities.keys` without parentheses (other pages use `qb.securities.keys()`; use the call form); the extended-hours snippet in the key-concepts page uses `self.add_equity(...)`. Use `qb.` in notebooks.
16. `lambda` of OptionUniverse `greeks` is exposed as `lambda_` in Python.
17. Pandas offset aliases in the docs ("5T", "5H") are old style; if they warn, use "5min", "5h" (standard pandas, not from QC docs).

---------------------------------------------------------------------
## 10. URL list (all fetched and read)
---------------------------------------------------------------------
research-environment.md ; research-environment/key-concepts/getting-started.md ; research-environment/key-concepts/research-engine.md ; research-environment/initialization.md ; research-environment/datasets/key-concepts.md ; research-environment/datasets/us-equity.md ; research-environment/datasets/indices.md ; research-environment/datasets/equity-options/key-concepts.md ; .../universes.md ; .../individual-contracts.md ; research-environment/datasets/index-options/key-concepts.md ; .../universes.md ; .../individual-contracts.md ; research-environment/charting.md ; .../charting/matplotlib.md ; .../charting/plotly.md ; research-environment/indicators.md ; .../data-point-indicators.md ; .../trade-bar-indicators.md ; research-environment/object-store.md ; writing-algorithms/datasets/algoseek/us-index-options.md ; .../algoseek/us-equity-options.md ; .../algoseek/us-equities.md ; writing-algorithms/datasets/quantconnect/us-index-option-universe.md ; .../us-equity-option-universe.md ; .../cash-indices.md ; writing-algorithms/historical-data/history-requests.md ; .../history-responses.md ; writing-algorithms/universes/index-options.md ; writing-algorithms/key-concepts/time-modeling/time-zones.md ; writing-algorithms/key-concepts/libraries.md ; cloud-platform/research/getting-started.md ; cloud-platform/research/deployment.md ; cloud-platform/organizations/resources.md ; cloud-platform/organizations/tier-features.md ; cloud-platform/organizations/object-store.md ; cloud-platform/object-store.md ; cloud-platform/projects/files.md ; cloud-platform/projects/code-sessions.md ; cloud-platform/projects/package-environments.md ; cloud-platform/security-and-ip.md ; cloud-platform/datasets/quantconnect/us-index-options.md ; cloud-platform/datasets/licensing.md ; lean-cli/projects/cloud-synchronization.md ; lean-cli/initialization/authentication.md ; ai-assistance.md ; ai-assistance/getting-started.md ; ai-assistance/predefined-agents/mia.md ; ai-assistance/mcp-server.md ; ai-assistance/mcp-server/key-concepts.md ; https://www.quantconnect.com/llms.txt ; https://www.quantconnect.com/services/inspector?type=T:QuantConnect.Data.UniverseSelection.OptionUniverse&language=python ; ...T:QuantConnect.Data.Market.Greeks...
