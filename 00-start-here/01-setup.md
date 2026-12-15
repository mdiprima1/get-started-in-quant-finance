# Setup

Complete these steps in week 1. They take about four hours.

## 1. GitHub

1. Create a GitHub account at github.com, or use your existing one. Use a professional username, close to your real name. Recruiters see it.
2. Create a new **public** repository on your own account. Recommended name: `quant-research`.
3. Copy the files in [templates/student-repo/](../templates/student-repo/) into it. Edit the README with your name, university and one sentence about your goal.
4. Install GitHub Desktop (desktop.github.com) if you have not used Git before. It lets you commit and push without the command line. Learn the command line later, with AI help.
5. Pin the repository on your GitHub profile page and add the link to your CV and your LinkedIn profile.

Commit often, with short messages that say what changed. Your commit history shows an interviewer that you did the work over weeks, in a sequence.

## 2. QuantConnect

1. Create a free account at quantconnect.com.
2. Complete the free "Boot Camp" tutorials on options (search the Learning Center for "Boot Camp"). They teach the platform's structure: algorithms, research notebooks, data and backtests.
3. Open a research notebook (a Jupyter notebook that runs in QuantConnect's cloud, next to its data). Run one cell that loads the S&P 500 index.
4. Read the documentation pages on index options:
   - Research notebooks: https://www.quantconnect.com/docs/v2/research-environment/datasets/index-options
   - Algorithms: https://www.quantconnect.com/docs/v2/writing-algorithms/universes/index-options
   - Dataset: https://www.quantconnect.com/datasets/algoseek-us-index-options

QuantConnect holds minute data for S&P 500 index options from January 2012. Its documentation states that the option data includes daily implied volatility and Greeks. The free tier is enough to start. If backtests queue or run out of memory, a paid tier is available; ask Marco before you pay for anything.

QuantConnect code is Python. QuantConnect keeps your project code in its cloud. Copy every notebook and algorithm you write into your GitHub repository at the end of each working session, so the repository always holds your current work.

## 3. AI tools

Use at least two of these:

| Tool | Use it for |
|---|---|
| Claude (claude.ai) or ChatGPT | Explaining concepts, planning analyses, reviewing your writing. |
| Claude Code or OpenAI Codex | Writing, running and fixing code in your repository on your computer. |
| QuantConnect's built-in AI assistant | Questions about the QuantConnect API. |

QuantConnect also publishes an MCP server, a connector that lets Claude read QuantConnect's documentation and run backtests from a chat. Set it up in week 3 or later, after you know the platform by hand.

Read [03-using-ai.md](03-using-ai.md) before you write code with AI.

## 4. Python on your computer (optional in week 1)

Install Python 3.11 or later from python.org, then `pandas`, `numpy`, `matplotlib`, `scipy` and `jupyter`. Ask an AI tool to walk you through it on your operating system. You need a local setup for interview coding practice, not for QuantConnect.

## Week 1 checklist

- [ ] GitHub repository is public, with your README.
- [ ] QuantConnect account works and one notebook cell runs.
- [ ] Two AI tools are set up.
- [ ] Repository link is on your CV and LinkedIn.
