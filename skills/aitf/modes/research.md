# Research mode (deep_research, 심층, 심층분석)

The leader plans and rules, the researcher investigates, the coder computes and checks, the presenter writes. Before the leader rules, every AI evaluates the others' work without names.

## Plan (leader)

Fix the question, the scope, the time window and the as-of date. Split it into 3 to 6 sub-questions and say what would count as an answer. Give the coder a job only if something can be computed, reproduced or tested (statistics, data, code, numbers quoted in sources); otherwise its AI joins in round 2. A simple fact check gets `quick`.

## Round 1: work (`r1-work/`)

- **researcher**: the full investigation of the sub-questions. OUTPUT as its rules say: conclusion, claim table, counter-evidence, not verified, search log.
- **coder**, when it has a job: the computation or reproduction, with the code or commands and their output.
- **leader**: an independent pass from another angle than the researcher's, for example databases and connectors (PubMed, ClinicalTrials.gov) or the strongest counter-case.
- `+file <path>`: copy the file into `r1-work/` as `<name>.answer.md`. This is how a report that the user exported by hand from the Deep research feature of the ChatGPT or Gemini app joins the run.

## Round 2: cross-evaluation (`r2-eval/`), skipped by `quick`

Run `aitf.sh pack <run-dir>/r1-work`. Every distinct AI in the cast then gets `@include ../r1-work/pack/for-<role>.md` (or `pack/all.md` if it wrote nothing in round 1) and must give, for each Answer:

1. a verdict mark on each key claim (`[+ AFFIRM]`, `[- REJECT]` or `[? HOLD]`, as core E.2 defines them), opening the cited source when it can;
2. what is missing, one-sided or out of date;
3. scores of 1-5 for factual accuracy, citation accuracy (does the source say that?), completeness, source quality (primary before secondary) and clarity.

## Verdict (leader): `<run-dir>/verdict.md`

The same sections and the same rules as in `judge.md`, including what to do when the leader is a peer. In addition:

- **Final claims**: only the claims that survived, each with its tag and source. List the removed claims with the reason.
- Check the evaluations too: a critique counts only if its evidence holds.

## Report (presenter): `<run-dir>/report.md`

Send `r3-report/presenter.prompt.md` with `@include ../verdict.md`. TASK: write the report for the stated reader in the user's language, from the verdict only. Then check the answer against `verdict.md`: every claim and number must match, and anything else is fixed or struck. Save the checked text as `report.md`.

Tell the user the conclusion in at most five lines, what stays `[? HOLD]`, the per-AI table and the path of `report.md`.
