# Experiments and reproduction (experiment)

1. Fix before the run: the inputs (version, hash), the code commit, the environment, the command, the seed, the number of repeats, the time and resource budget, and the stopping condition. Never overwrite an earlier result.
2. Check on a small input first: duplicate keys, missing values, split boundaries, leakage over time (information that was not available at that point).
3. Compare fairly: give a simple baseline, a strong existing method and the proposed method the same information, tuning budget and evaluation conditions. Split the contributions with ablations.
4. Do not pick the favorable seeds or runs. Write the planned and the completed repeats together, and keep failed and invalid runs.
5. When a run fails, keep a technical failure (code, environment) apart from a rejected hypothesis. Under the same conditions, do not run the same thing again.
6. Reproduce without looking at the original conclusion: compute the metric again from the raw values, with a computation other than the existing evaluation function. Compare before rounding.
7. Set the tolerance before seeing the result. For a mixed tolerance, $|new - ref| \le atol + rtol \cdot |ref|$. Count missing and infinite values apart first. Never widen the tolerance after seeing the result.
8. On a mismatch, find where the results first diverge, in the order input → preprocessing → split → prediction → aggregation → table. Make one minimal fix there, then check again with the same criteria.
9. A reproduction verdict is one of: match / partial match / mismatch / cannot verify. Write a self-check apart from an independent reproduction. A number not yet reproduced independently stays a candidate.
10. Answer format: run ID → gap between target and actual value (effect size, uncertainty) → command run and where its output is → verdict → next check and its switching rule.
