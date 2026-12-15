# Building research with AI

AI tools write most of the code in this program. You remain responsible for every line and every number. An interviewer will ask you why you made a choice in your code, and "the AI wrote it" ends the interview.

## The rules

1. **You write the question; the AI writes the code.** Write the hypothesis, the data, the period and the calculation in plain English first. Give that text to the AI. A precise request produces correct code; a vague request produces plausible code.
2. **Ask for small pieces.** Request one function or one notebook cell at a time. Run it and check the output before you ask for the next piece.
3. **Check every result by hand once.** For one day, recompute the number step by step in a separate notebook cell, using only arithmetic you can follow, and compare it with the code's output. Do not copy QuantConnect data out of the platform to do this. If they differ, the code is wrong until you prove otherwise.
4. **Check the API against the documentation.** AI tools often invent QuantConnect functions or use old names. When code fails, paste the error and the relevant documentation page into the AI, not the error alone.
5. **Ask the AI to explain, then explain it back.** After each piece of code, ask: "Explain this line by line." Then close the chat and explain it out loud in your own words. If you cannot, you do not understand it yet.
6. **Ask the AI to attack your result.** Use a second chat with this request: "Here is my method and result. List every way this result could be wrong: look-ahead bias, survivorship, wrong timestamps, missing costs, overfitting." Address each point in your notes.
7. **Keep a prompt log.** Save the prompts that produced important code in your project folder (`prompts.md`). It shows how you work and lets you reproduce the work.
8. **Never let the AI write your conclusions.** The AI can edit your paper for clarity. The findings and their interpretation are yours.

## A sample prompt for the Block 5 notebook (week 3)

> I am a university student learning options research on QuantConnect. I want to measure, for every trading day from 1 June 2022 to 31 December 2025, the price at 10:00 New York time of the at-the-money SPXW call and put that expire the same day, and the S&P 500 index level at 10:00 and at 16:00. Write a QuantConnect research notebook cell that does this for one day only, 3 January 2023, and prints the result. Use the current QuantConnect Python API (snake_case names). Use the documentation at https://www.quantconnect.com/docs/v2/research-environment/datasets/index-options. Explain each line.

## Where AI is not allowed

Interviews test probability, mental arithmetic and coding without AI. Practise those without AI tools. See [01-interview-prep/README.md](../01-interview-prep/README.md).
