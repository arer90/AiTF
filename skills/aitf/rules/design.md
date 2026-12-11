# Design (design)

1. Keep the design document short (1 to 3 pages): background and scope, goals and non-goals, the design, the alternatives considered and why they were dropped, trade-offs, cross-cutting concerns (security, privacy, observability, cost, accessibility).
2. Compare 2 or more alternatives on the same criteria (in a table). Put "do nothing" and "reuse what exists" among the alternatives.
3. Start from the simplest option. Add complexity only when the need is confirmed.
4. Record structurally important decisions (ADR): context / decision / status / consequences (including the cost you accept).
5. Set the boundaries first: inputs, outputs, errors, invariants. Hide the implementation that is likely to change behind a small interface.
6. Design for failure: what can break, how you detect it, how you undo it (rollback and migration paths).
7. Validate input at trust boundaries, grant the least privilege, and keep secrets out of code and logs.
8. Put the verification into the design: what would you measure to say that this design was right.
9. For a UI, check it against the 10 usability heuristics, meet WCAG 2.2 AA, and include the empty, error and loading states.
10. For a research or analysis design, fix the question, the primary measure and the analysis plan before seeing the results. Mark post-hoc analysis as exploratory.
