# Get Started in Quant Finance

This repository is a coaching guide from Marco Di Prima for Justin, a sophomore at Yale University who wants a markets role at an investment bank or a hedge fund. Marco is a former Managing Director at JPMorgan and Lehman Brothers and coaches Justin through this program.

Justin: this repository holds guidance only. **You build your own work in your own GitHub repository.** Recruiters and interviewers look at your repository, not this one.

## What you finish with

After the 12-week program you have six things:

1. A public GitHub repository with one complete research project on same-day S&P 500 index options, with notebooks, backtest code and a written paper.
2. Working knowledge of option pricing, implied and realised volatility, and all the Greeks (the measures of how an option price reacts to the index, to time, to volatility and to interest rates).
3. An understanding of market maker gamma: how the dealers who take the other side of customer option trades hedge, and how that hedging can dampen or amplify index moves.
4. A daily GEX index (dealer gamma exposure) for the S&P 500, built in QuantConnect.
5. An evaluation of seven core volatility strategies, from selling puts to selling same-day straddles.
6. The ability to use QuantConnect, a cloud platform for market research and backtests, and AI tools to write and check Python code that you can explain line by line, plus preparation for the probability, statistics and coding questions that markets interviews test without AI.

## Timeline

Summer 2028 internship applications at the large banks open in January 2027. The program is built for that calendar:

| Weeks | Dates (2027) | Outcome |
|---|---|---|
| 1–4 | 4 Jan – 31 Jan | **Foundations.** You learn eight building blocks of options, two per week. Each block has a notebook exercise and a strategy backtest on SPY and its options in QuantConnect. Your repository is public and your CV lists the project. |
| 5–7 | 1 Feb – 21 Feb | You measure the same-day volatility premium on every trading day since June 2022, then backtest it with realistic trading costs. |
| 8–9 | 22 Feb – 7 Mar | You build a daily GEX index in QuantConnect and test whether dealer gamma changes how much the index moves. |
| 10 | 8 Mar – 14 Mar | You evaluate seven core volatility strategies side by side. |
| 11–12 | 15 Mar – 28 Mar | You run the held-back final year once, write the paper and practise explaining the project in an interview. |

The foundations come first on purpose: you learn each concept with a notebook and a strategy you run yourself before you handle large datasets. Interview preparation runs in parallel every week. Apply as soon as applications open; do not wait for the project to finish. An interviewer values a project in progress that you understand more than a finished project you cannot explain.

## How to use this repository

Read the files in this order:

1. [00-start-here/01-setup.md](00-start-here/01-setup.md): accounts and tools, and how to create your own repository.
2. [00-start-here/02-how-we-work.md](00-start-here/02-how-we-work.md): the weekly coaching routine.
3. [00-start-here/03-using-ai.md](00-start-here/03-using-ai.md): the rules for building research with AI.
4. [tutor/README.md](tutor/README.md): set up the program tutor, an AI assistant primed for this program and for QuantConnect, in Claude or ChatGPT.
5. [projects/01-0dte-spx-options/](projects/01-0dte-spx-options/): the first project. Start with the PDF brief.
6. [01-interview-prep/README.md](01-interview-prep/README.md): the weekly interview drills and the CV entry.
7. [resources/reading-list.md](resources/reading-list.md): books and papers, in the order to read them.

[templates/student-repo/](templates/student-repo/) holds files to copy into your own repository.

## Contents

```
00-start-here/          setup, coaching routine, rules for AI
01-interview-prep/      weekly drills, CV entry, interview questions about your project
projects/
  01-0dte-spx-options/  project brief (PDF) and hypotheses
templates/student-repo/ files to copy into your own repository
tutor/                  the program tutor: instructions and knowledge files for Claude or ChatGPT
resources/              reading list
```

New projects and notes from coaching sessions are added here over time.

## Contact

| Person | Role | Email | Phone |
|---|---|---|---|
| Justin | Student, Yale University | justin.solimine@yale.edu | +1 (775) 338-5693 |
| Marco Di Prima | Coach | mdiprima@mac.com | +1 (480) 440-0103 |

## Disclaimer

This repository is for education. It contains no investment advice. Every result in it, and in your repository, is a backtest: a simulation on past data, which does not show what future trading would earn.
