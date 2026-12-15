# Interview preparation

Markets interviews at banks and hedge funds test five things. AI tools are not allowed in any of them.

| Area | What they test | How to practise |
|---|---|---|
| Mental arithmetic | Speed and accuracy under time pressure | Zetamac arithmetic game (arithmetic.zetamac.com), 10 minutes a day. Target: a score above 40 by February. |
| Probability and brainteasers | Expected value, conditional probability, combinatorics | Zhou, *A Practical Guide to Quantitative Finance Interviews*: chapters 2 and 4. Crack, *Heard on the Street*. Five problems a week, written out in full. |
| Statistics | Regression, distributions, hypothesis tests | Your own project. Explain every statistic you report. |
| Markets | Current market levels, what moved and why, how options are priced | Read the *Financial Times* or *Wall Street Journal* markets pages daily. Know the S&P 500 level, the VIX level, the 10-year Treasury yield and the latest Fed decision on the morning of every interview. |
| Coding | Python data manipulation, sometimes a short algorithm problem | Rewrite one function from your project each week without AI, in a QuantConnect notebook. Two LeetCode "easy" problems a week on the LeetCode website. |

Hedge fund and trading firm interviews weight probability and coding more heavily. Bank sales and trading interviews weight markets knowledge, a market pitch and fit more heavily. Prepare for both.

## Your project in the interview

The project gives you a story that no other candidate has. Prepare these answers in writing, then say them out loud:

1. **The 60-second version.** What you tested, on what data, what you found, and what you would do next.
2. **Why do option sellers earn a premium?** Who buys same-day options, and why are they willing to overpay?
3. **What is the gamma of an at-the-money option one hour before expiry, and why does it matter to the seller?**
4. **How did you model trading costs and fills?**
5. **How do you know your result is not overfitting?** Name the data you held back and the number of rule variations you tried.
6. **What was the worst day for your strategy, and what happened in the market that day?**
7. **What is GEX, how did you compute it, and what assumption does it rest on?**
8. **Dealers are short gamma and the market falls 2% before lunch. What happens next, and why?**
9. **Explain vanna and charm, and why they matter to a dealer on expiry day.**
10. **Which of the seven volatility strategies would you hold through a crash, and which would you avoid?**
11. **What would you change if you had a trading desk's data and systems?**

Marco runs a mock interview on these questions in week 12.

## CV entry

Add the project to your CV in week 2, as soon as the first notebook runs. Update the result line as the project progresses.

**Week 2 version:**

> **Same-day S&P 500 options research** (independent project, Jan 2027 – present) · github.com/your-username/quant-research
> - Building a dataset of intraday SPX option prices for every trading day since May 2022 on QuantConnect, in Python.
> - Testing whether same-day options are priced above the index moves they insure, net of trading costs.
> - Building a daily index of options market maker gamma exposure (GEX) and evaluating seven core volatility strategies.

**Final version (week 12)** replaces the second bullet with the measured result, with its period: for example, "Found that X, over 1 June 2022 – 31 Dec 2025; the result [held / did not hold] on the 2026 held-back year."

A negative result is a valid CV entry. A clear test that rejects a popular trading idea is good research.

## Application checklist (January 2027)

- [ ] CV with the project entry and the GitHub link, reviewed by Marco.
- [ ] LinkedIn profile updated with the same entry.
- [ ] List of target firms and programs with application opening dates, checked on each firm's careers page.
- [ ] Yale Office of Career Strategy guidance on summer 2028 internships read.
- [ ] A 60-second answer to "Walk me through your project" and "Why markets?".
