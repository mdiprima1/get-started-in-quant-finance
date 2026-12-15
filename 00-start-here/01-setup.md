# Setup

Complete these steps in week 1. They take about three hours.

You write and run all Python code in QuantConnect, in your web browser, on the free account. You install nothing on your computer.

## 1. GitHub

1. Create a GitHub account at github.com, or use your existing one. Use a professional username, close to your real name. Recruiters see it.
2. Create a new **public** repository on your own account. Recommended name: `quant-research`.
3. Copy the files in [templates/student-repo/](../templates/student-repo/) into it. Edit the README with your name, university and one sentence about your goal.
4. Add files through the GitHub website: open a folder in your repository, choose "Add file", then "Upload files", and write a short message that says what changed.
5. Pin the repository on your GitHub profile page and add the link to your CV and your LinkedIn profile.

Commit often, with short messages that say what changed. Your commit history shows an interviewer that you did the work over weeks, in a sequence.

## 2. QuantConnect

1. Create a free account at quantconnect.com.
2. Complete the free "Boot Camp" tutorials on US equities and on options (search the Learning Center for "Boot Camp"). They teach the platform's structure: algorithms, research notebooks, data and backtests.
3. Open a research notebook (a Jupyter notebook that runs in QuantConnect's cloud, next to its data). Run one cell that loads the S&P 500 index.
4. Read the documentation pages on index options:
   - Research notebooks: https://www.quantconnect.com/docs/v2/research-environment/datasets/index-options
   - Algorithms: https://www.quantconnect.com/docs/v2/writing-algorithms/universes/index-options
   - Dataset: https://www.quantconnect.com/datasets/algoseek-us-index-options

QuantConnect holds minute data for S&P 500 index options from January 2012. Its documentation states that the option data includes daily implied volatility and Greeks. The program is designed for the free account. If you hit a limit on the free account, tell Marco before you pay for anything.

QuantConnect keeps your project code in its cloud. At the end of each working session, copy the code you changed into your GitHub repository: algorithms as `.py` files, and notebook code cells as a `.py` file or a notebook with all outputs cleared.

**QuantConnect's data rules.** QuantConnect's terms of service forbid taking its data off the platform: prices, quotes, implied volatility, Greeks and open interest, in any form, including notebook outputs, logs, spreadsheets and screenshots of data tables. Commit code, strategy statistics (returns, volatility, drawdowns) and equity-curve charts. Do not commit raw data or notebook outputs that show it. Check numbers by hand inside QuantConnect, in a separate notebook cell. If you are unsure whether something counts as data, ask Marco.

**Free-account limits.** The free account has one research node, a 15-minute limit per notebook cell, 25 files and 32 KB per file in a project, and no Object Store (QuantConnect's cloud file storage). Split long calculations into several cells.

## 3. AI tools

Use at least two of these. All of them run in the web browser:

| Tool | Use it for |
|---|---|
| Claude (claude.ai) or ChatGPT | Explaining concepts, planning analyses, reviewing your writing. |
| QuantConnect's built-in AI assistant | Questions about the QuantConnect API. |

Then set up the program tutor, following [tutor/README.md](../tutor/README.md). It takes about 10 minutes and gives your AI tool the program, a QuantConnect reference and tested code examples.

Read [03-using-ai.md](03-using-ai.md) before you write code with AI.

## Week 1 checklist

- [ ] GitHub repository is public, with your README.
- [ ] QuantConnect account works and one notebook cell runs.
- [ ] Two AI tools are set up, and the program tutor runs in one of them.
- [ ] Repository link is on your CV and LinkedIn.
