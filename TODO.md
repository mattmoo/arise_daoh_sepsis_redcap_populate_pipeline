# TODO

Checked against commit `101304a` (16 Dec 2026).

## Code

- [ ] **Run and inspect.** Nothing since `68a190e` has been run. Full rerun
  expected (new dither invalidates every fit). Check: no duplicate-row stop in
  the ladder tables; § cells and footer proportions look right; tau plot
  shading sits where the curves leave zero; caption proportions present.

## Decisions

- [ ] **Interaction estimand**: confirm with Peter that the DiD power curves go
  in the report as exploratory, and that `control_ratio = 1` is the right
  assumption.

## Numbers and checks for methods.md

- [ ] n for each population (from the attrition table).
- [ ] Dither sensitivity: redraw `daoh_jittered` under 5 to 10 seeds, refit the
  primary exposure contrasts, and report the range.
- [ ] n with incomplete chart review.
- [ ] Confirm the source extract was defined by A41 only, and what the
  `audit_diags_lookup` infection code list contains.
- [ ] Confirm with the Ministry how `Dom_average_NZDep2023` was constructed.
- [ ] Code availability statement (repo URL or "on request").

## Infrastructure

- [ ] Network share writes failing with ENOSPC: with IT.