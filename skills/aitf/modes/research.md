# Hyper Research (hyper_research, hyper) — Multi-AI Deep Research

The leader plans and rules, the researcher investigates, the coder computes and checks, the presenter writes. Before the leader rules, every AI evaluates the others' work without names.

## Plan (leader)

If the researcher has no web search (a local model), say so in the plan: its claims rest on what the model knows and on the files given. Fix the question, the scope, the time window and the as-of date. Split it into 3 to 6 sub-questions and say what would count as an answer. Give the coder a job only if something can be computed, reproduced or tested (statistics, data, code, numbers quoted in sources); otherwise its AI joins in round 2. A simple fact check gets `quick`. Also set the stopping rule (research rule 16) and name the decision the research could change.

**Open problems** ("why does X happen", "how could we improve Y", a new study idea): before the sub-questions, the leader states the problem without naming a solution, then asks for 2 to 4 candidate mechanisms that work on different principles, at least one taken from another field, each mapped to a measurable variable, plus a simple baseline. Each candidate gets the observation that would tell it apart from the others. Do not force an analogy that does not map. If the user asked for ideas only, the run stops at the verdict with the recommended first test and its switching rule: no report, no journal search.

## Round 1: work (`r1-work/`)

Each prompt holds only the public question, scope, as-of date, budget and exclusions. Never put a preferred conclusion or another AI's answer in a round-1 prompt.

- **researcher**: the full investigation of the sub-questions, with extra weight on independent contradicting results, corrections and retractions, and the conditions where a counter-example does or does not apply. OUTPUT as its rules say: conclusion, claim table, counter-evidence, not verified, search log.
- **coder**, when it has a job: trace data versions, equations and reported statistics to their source and recompute them, with the code or commands and their output. Keep completed calculations apart from proposed ones.
- **leader**: an independent pass from another angle than the researcher's: the definitions, the closest competing study and when the claimed distinction holds, databases and connectors (PubMed, ClinicalTrials.gov) or the strongest counter-case.
- **web roles** (`<role> = web <app> <model>` in the cast): user-run research in ChatGPT, Gemini or Claude. When asked for all three websites, include web_chatgpt, web_gemini and web_claude as separate roles, alongside any explicitly approved API role. In ChatGPT Work, prepare the prompts here and have the user select Deep research in Chat. A keyword alone does not confirm activation. If a tool is unavailable, keep its role WAITING unless the user skips it. Never substitute a normal search or an API answer. Give each one a copy of the researcher's prompt, word for word, so that every app answers the same question; `aitf.sh` also gives it the researcher's rule topics unless the user set its own. Start them with the others: `aitf.sh run` prints `WAITING` for each and writes the steps to `<role>.answer.md.log`. Show the user those steps (the address, the model to pick, the `.sent.md` file to paste, where to save the report) and wait. When the user says a report is saved, run `aitf.sh run <run-dir>/r1-work <role>` to confirm it. A role the user skips is dropped and named in the plan table. Web roles take no part in round 2.
- `+file <path>`: copy the file into `r1-work/` as `<name>.answer.md`, for a report the user already has.

## Round 2: cross-evaluation (`r2-eval/`), skipped by `quick`

Run `aitf.sh pack <run-dir>/r1-work`. Every distinct AI in the cast then gets `@include ../r1-work/pack/for-<role>.md` (or `pack/all.md` if it wrote nothing in round 1) and must give, for each Answer:

1. a verdict on each key claim (agree, disagree or hold, as core E.2 defines them), opening the cited source when it can;
2. what is missing, one-sided or out of date;
3. scores of 1-5 for factual accuracy, citation accuracy (does the source say that?), completeness, source quality (primary before secondary) and clarity;
4. the problems that would change the conclusion, as core E.8 and E.9 say.

## Verdict (leader): `<run-dir>/verdict.md`

The same sections and the same rules as in `judge.md`, including what to do when the leader is a peer. In addition:

- **Final claims**: only the claims that survived, each with its tag and source. List the removed claims with the reason.
- Check the evaluations too: a critique counts only if its evidence holds.
- **What would change it**: the condition or observation under which the conclusion flips, and the next check with its switching rule. Give each result its status (core A.12).

Before reporting, record each decision-critical citation in the verdict with identifier, source version, location, claim and support status. Verify the identifier against the original record, then check the passage in context, including conflicting results. For a local plain-text original, `aitf.sh cite <file> <identifier> <passage>` checks literal presence only. An identifier in the bibliography or matching words alone cannot establish support. Hold unverifiable claims and exclude them from established findings. Carry the agreed goal, constraints and acceptance results into the verdict.

## Report (presenter): `<run-dir>/report.md`

Send `r3-report/presenter.prompt.md` with `@include ../verdict.md`. TASK: write the report for the stated reader in the user's language, from the verdict only. Then check the answer against `verdict.md`: every claim and number must match, and anything else is fixed or struck. Save the checked text as `report.md`.

Tell the user the conclusion in at most five lines, what stays on hold, the per-AI table and the path of `report.md`.
