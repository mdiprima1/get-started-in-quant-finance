# [Project title]

Copy this file to `projects/01-0dte-spx-options/README.md` in your repository.

## Question

[One sentence, testable.]

## Hypothesis (committed on [date], before any data was examined)

- **Hypothesis:** [statement]
- **Data:** [instrument, source, resolution]
- **Period:** [in-sample dates] · held-back period: [dates], examined once in week 10
- **Measurement:** [the exact calculation]
- **Decision rule:** [what result counts as support, decided in advance]

## Result

[Two or three sentences with numbers and the period. Filled in at the end.]

## Folder contents

| File | Content |
|---|---|
| `notebooks/00_payoffs.ipynb` | Block 1: option values at expiry |
| `notebooks/01_volatility.ipynb` | Block 3: realised volatility of SPX |
| `notebooks/02_black_scholes.ipynb` | Blocks 4 and 6: pricing, implied volatility, Greeks |
| `notebooks/03_first_day.ipynb` | Block 5: one day of data, checked by hand |
| `notebooks/04_dataset.ipynb` | The full daily dataset |
| `notebooks/05_hypothesis_test.ipynb` | The test of the hypothesis |
| `algorithm/main.py` | The QuantConnect backtest |
| `paper/paper.pdf` | The written paper |
| `prompts.md` | The AI prompts that produced important code |
| `weekly-log.md` | The weekly notes |
