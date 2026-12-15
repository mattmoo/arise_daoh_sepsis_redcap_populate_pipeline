# TODO

Checked against commit `68a190e` (16 Dec 2026).

## Code

- [ ] **Tau plot caption.** `build_regression_tau_plot()` returns `p_zero`;
  append the per-group proportions at zero to the caption in the write step
  (for example `unique(p_zero$p_zero_by_group)`).
- [ ] **Remove censoring from `fit_regression_model()`.** The `p_zero_*`,
  `below_zero_mass` and censoring block is superseded by the per-exposure
  calculation in `extract_regression_effects()`. Its values were pooled across
  exposures, so they shouldn't be used. Drop `zero_mass_censor` from the call in
  `_targets.R` at the same time.
- [ ] **Remove unused dither options.** With `regression_dither_method =
  "column"`, `regression_dither_reps` and the `"rq"`/`"none"` paths in
  `fit_regression_model()` do nothing. The docstring still describes fit-time
  dithering as an option.
- [ ] **Footnote wording.** `regression_group_dt` in `_targets.R`: "m3_comp
  substitutes..." should read "The vital sign components model substitutes...".
- [ ] **Formula docstring.** `R/build_regression_formula.R` mentions n = 272;
  update or remove.
- [ ] **Plot styling.** `floor_fill` and `transition_fill` default to greys
  inside `build_regression_tau_plot()`; pass them from a target if styling
  should live at the output stage.

## Decisions

- [ ] **Population reference weights**: accept fixed observed weights in the
  bootstrap (as stated in methods), or re-estimate them per resample. The
  latter needs a custom statistic rather than a fixed hypothesis matrix.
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