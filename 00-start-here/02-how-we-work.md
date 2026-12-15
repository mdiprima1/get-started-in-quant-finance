# How we work

## The weekly routine

1. **Sunday:** you write a weekly note in your repository (template: [weekly-log.md](../templates/student-repo/weekly-log.md)). It states what you did, what you found, what failed and your plan for next week. Keep it under one page.
2. **One call per week, 45 minutes.** Marco reads your note and your commits before the call. The call covers results and the next step, not setup problems. In weeks 1–4, each call reviews the results notes and the check questions for the building blocks of that week.
3. **Between calls:** open a GitHub issue in your own repository for any question, and tag Marco. Write the question so that someone can answer it without a call: what you tried, what happened, what you expected.

## Working standards

1. **Results before polish.** Every week ends with a committed result: a number, a chart or a failed test. A failed test is a result.
2. **Write the hypothesis before you look at the data.** Commit the hypothesis, the test and the decision rule first. The commit date proves the order. This is called pre-registration.
3. **Hold back the most recent 12 months of data** until week 11. You test on it once, at the end. A result that only works on data you have already examined is not evidence.
4. **Every number states its period and its data.** Write "SPX 0DTE options, 1 June 2022 to 31 Dec 2025, 10:00 to 16:00 ET", not "over the sample".
5. **Model the trading costs.** Sell at the bid and buy at the ask. Add commissions and exchange fees. A short-option strategy that ignores the bid-ask spread is not a result.
6. **You must be able to explain every line of code.** See [03-using-ai.md](03-using-ai.md).

## Time budget

Plan 10 to 12 hours a week:

| Activity | Hours per week |
|---|---|
| Project work | 6–7 |
| Reading | 2 |
| Interview drills | 2–3 |
