# Task mode

Role-split work on something to build or change.

1. **Plan (leader)**, under the plan rules: goal, non-goals, a done-when check that can be run, steps, risks. A design that is not obvious gets a mini design doc first, judged in one round of judge mode before any code is written.
2. **Round 1** (`r1-work/`): the researcher finds what is unknown (docs, API facts, prior art) and the coder implements.
   - Default: the coder is read-only and returns the change as one unified diff in a fenced block, plus the commands that verify it. After the leader's review, save the diff to a file and apply it with `git apply --check`, then `git apply`.
   - Write mode, codex only: the coder edits files in the current directory itself. Use it only when the user says yes to exactly that, in a git repository whose `git status` is clean, by running `AITF_WRITE=coder aitf.sh run <round-dir>`. Review the result with `git diff`.
3. **Round 2** (`r2-eval/`): the other AIs judge the diff with the code criteria in `judge.md`. Each sees only the goal and the diff.
4. **Decision (leader)**: run the done-when check yourself. Accept, or send one fix list back to the coder; two fix rounds at most. Report failures as they are.
5. **Summary (presenter)**: what changed, why, how it was verified (commands and results) and what is left.
