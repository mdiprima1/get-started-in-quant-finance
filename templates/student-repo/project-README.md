# [Project title]

Copy this file to `projects/01-0dte-spx-options/README.md` in your repository.

## Question

[One sentence, testable.]

## Hypothesis (committed on [date], before any data was examined)

- **Hypothesis:** [statement]
- **Data:** [instrument, source, resolution]
- **Period:** [in-sample dates] · held-back period: [dates], examined once in week 11
- **Measurement:** [the exact calculation]
- **Decision rule:** [what result counts as support, decided in advance]

## Result

[Two or three sentences with numbers and the period. Filled in at the end.]

## Folder contents

| File | Content |
|---|---|
| `foundations/block-1/` … `block-8/` | Per block: `notebook.ipynb`, `main.py` (the strategy backtest) and `results.md` (the results note) |
| `notebooks/dataset.ipynb` | The full daily same-day option dataset |
| `notebooks/hypothesis_1.ipynb` | Test of Hypothesis 1: the same-day premium |
| `notebooks/gex.ipynb` | The daily GEX index and the gamma flip |
| `notebooks/hypothesis_2.ipynb` | Test of Hypothesis 2: dealer gamma and index moves |
| `strategies/` | The seven core volatility strategies and their comparison table |
| `algorithm/main.py` | The QuantConnect backtest |
| `paper/paper.pdf` | The written paper |
| `prompts.md` | The AI prompts that produced important code |
| `weekly-log.md` | The weekly notes |
