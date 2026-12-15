# The program tutor

This folder sets up an AI tutor for the 12-week program. It works with Claude or ChatGPT. Compared with a plain chat, the tutor:

1. Knows the program: the week you are in, the exercises, the files you commit and the check questions.
2. Writes QuantConnect code from a QuantConnect reference and tested code examples, instead of from memory.
3. Checks your work against a list of known QuantConnect pitfalls, such as time zones, bar timestamps and option expiry.
4. Enforces the research rules: hypothesis first, held-back data, trading costs, one day checked by hand.
5. Teaches step by step, asks you to explain code back, and does not write your conclusions.
6. Runs mock interviews on request.

## Files

| File | Use |
|---|---|
| `instructions.md` | The tutor's instructions. Paste them into the project's instruction field. |
| `knowledge/program-map.md` | Week-by-week work, files to commit, check questions. |
| `knowledge/quantconnect-lean-guide.md` | How to write correct, efficient QuantConnect code: engine rules, options, research notebooks, pitfalls. |
| `knowledge/code-examples.md` | Tested QuantConnect code for the program's recurring tasks. |
| `../projects/01-0dte-spx-options/0DTE-SPX-Options-Project-Brief.pdf` | The project brief. |

## Set up in Claude (about 10 minutes)

1. Open claude.ai and create a new Project named "Quant program tutor".
2. Open the project's instructions ("Set project instructions") and paste the full text of `instructions.md`.
3. Add to the project knowledge: the three files in `knowledge/` and the project brief PDF. Download each file from GitHub first (open the file, then "Download raw file").
4. Start every working session as a new chat inside this project.

## Set up in ChatGPT (about 10 minutes)

1. In ChatGPT, create a new Project (or a custom GPT if your plan offers it).
2. Paste the full text of `instructions.md` into the project instructions (in a custom GPT: the "Instructions" field).
3. Upload the three files in `knowledge/` and the project brief PDF as project files (in a custom GPT: "Knowledge").
4. Start every working session as a new chat inside this project.

## If your plan has no projects

Start each chat by uploading the four files and pasting `instructions.md` as the first message, followed by "Follow these instructions for this whole chat."

## How to start a session

Write, for example: "Week 2, Block 3. Last session I finished the Block 2 results note. Here is my weekly log: ..."

To practise for interviews, write "interview mode". Write "end interview" to stop.

## Keep it current

Marco updates these files during the program. Download them again from GitHub when he tells you, and replace the old copies in your project.
