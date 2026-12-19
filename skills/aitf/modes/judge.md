# Judge mode (aitf judge)

Several AIs answer one subject independently, read each other's answers without names, evaluate them, and the leader rules.

**Subject**: a question, claim, decision, plan, design, document, diff or an earlier AiTF report. Bring files in with `@include <path>` (relative to the prompt file, or absolute). Write the subject and its context once, to `<run-dir>/subject.md`, and put `@include ../subject.md` in every prompt of the run.

**Panel**: every distinct AI (provider and model) in the cast. The leader chairs. With fewer than two AIs available, say so and stop.

**Criteria**: choose 3 to 5 that fit the subject and put the same list in every prompt.

| Subject | Criteria |
|---|---|
| claim or question | correctness, evidence, reasoning, completeness |
| plan or design | fit to the goal, alternatives and trade-offs, risk, feasibility, simplicity |
| code or diff | correctness, security and risk, simplicity and maintainability, tests |
| document or report | accuracy, sourcing, clarity, usefulness to the reader |
| research idea or study design | distinct mechanisms, a deciding observation, fair comparison and controls, feasibility, simplest baseline |
| experiment result | validity of the comparison (leakage, matched budgets), uncertainty, reproducibility, scope of the claim |

When the whole subject is inside the prompt (code, a design, a calculation) and no outside fact is needed, run with `AITF_SEARCH=0`: it saves tokens on every codex call.

The `coding` rules are for writing code. Unless the subject is code or a diff, write `rules.coder = ` and the coder's other topics (`aitf.sh roles` lists them) to `<run-dir>/roles.conf`, and say so in the plan.

## Round 1: independent opinions (`r1-opinion/`)

Each panelist answers alone and sees no other answer.

OUTPUT: 1) position in at most three lines 2) reasons, one per line: claim | evidence or source | tag 3) when judging an artifact, a score of 1-5 per criterion with one line of reason 4) confidence as a band with its basis (core A.13), and the evidence that would change the position.

## Round 2: exchange and evaluation (`r2-exchange/`)

Run `aitf.sh pack <run-dir>/r1-opinion`. Each panelist's prompt then has `@include ../subject.md`, `@include ../r1-opinion/pack/for-<role>.md` and `@include ../r1-opinion/pack/own-<role>.md` (the start of its own round-1 answer, where its position is), never a round-1 prompt or a whole round-1 answer. Each panelist must give, for each Answer:

1. its strongest and its weakest point;
2. a verdict on each key claim (agree, disagree or hold, as core E.2 defines them) with evidence, opening the cited source when it can;
3. a score of 1-5 per criterion;

and then its own final position: kept or changed, and the evidence that caused the change.

## Verdict (leader): `<run-dir>/verdict.md`

Write your own round-2 evaluation before you read the others, and open `pack/labels.tsv` only when you start the verdict.

- **Ruling**: the answer, its confidence as a band with its basis (core A.13), and what it rests on. Give each major decision and each inferred claim in the Claims table a band too.
- **Claims**: claim | held by | verdict (agree, disagree or hold, as core E.2 defines them) | confidence band and basis | evidence. Settle each disputed claim that matters by opening a primary source or running the computation yourself, not by counting votes. What you could not check stays hold. Order the rows by verdict: agree, then disagree, then hold.
- **Positions**: who kept and who changed, and why. Keep dissent with its reasoning.
- **Scores**: per AI, the mean of the scores the *other* AIs gave it for each criterion, and how many of its critiques your checks confirmed or refuted.
- **Open questions**, and what would settle them.

Write the ruling and the claims first, as content. Put Positions and Scores after them under their own heading, `AI evaluation`, so the evaluation reads apart from the answer. Wherever an AI is named, put its mark (SKILL.md, "Marks") before the name.

One extra round at most, and only when a dispute decides the ruling: put one targeted question to the AI that can supply the missing evidence, with `aitf.sh ask <role> <prompt-file> <answer-file>`.

**If the leader is a peer**: run `aitf.sh pack <run-dir>/r2-exchange Evaluation`, then send `r3-verdict/leader.prompt.md` with `@include ../r1-opinion/pack/all.md` and `@include ../r2-exchange/pack/all.md`. Ask for the sections above, using labels only, and say that a label names the same AI in both packs: Evaluation A was written by the author of Answer A. Save the answer as `verdict.md` and append both `labels.tsv` tables so the names are known.

Tell the user the ruling in at most five lines, then the claims by verdict (agree, disagree, hold), the dissent, the score table and the path of `verdict.md`. A follow-up question to one AI goes through `aitf.sh ask`.
