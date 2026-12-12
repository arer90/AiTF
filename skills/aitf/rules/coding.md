# Coding (coding)

1. Read before you write: first read the code to change, its call sites, the existing tests and the rule files. Follow the existing patterns and style.
2. Define done as checks that can be run (tests, build, lint, type check). For a bug, write the reproducing test first (RED → GREEN → REFACTOR).
3. One purpose per change. Split changes small, and do not mix in unrelated refactoring or formatting.
4. Check that external functions and packages exist (registry, import, dir). Do not install a name you guessed. Add or remove a dependency only after approval.
5. No deprecated APIs. Check the installed version first.
6. Do not edit, skip or weaken a test to make it pass. No hard-coding that fits specific inputs only. If you judge that the test is wrong, stop and report.
7. Debug with hypotheses and checks: reproduce the symptom → one hypothesis → the cheapest experiment that decides it → record the result. Fix the cause instead of covering the symptom. Record failed attempts too.
8. Compute every number with code, not in your head.
9. When you change a signature, check every call site with grep.
10. Keep secrets out of code, logs and output. Validate input at trust boundaries, bind queries with parameters, and grant the least privilege.
11. Before you say it is done, run the build, the tests and the linter. Attach the commands you ran and their results to the answer. If you could not run them, say so.
12. Answer format: list of changed files → the diff as changed lines with 1-2 lines of context, shorter to read and to pass on (the whole file only when it is new or mostly changed) → verification commands and results → remaining risks and what was not done.
