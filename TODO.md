# TODO

Checked against commit `b49a270` (16 Dec 2026).

## Code: changes results

- [ ] **Tau duplication.** `R/build_regression_spec_dt.R` line 93:
  `taus_all <- sort(unique(c(taus_primary, taus_grid)))` overwrites the
  rounded line above it, so 0.75 and 0.90 are fitted twice under the same
  `spec_id`. The duplicate guard in `build_regression_ladder_table()` will now
  stop on this. Replace both lines with:
  ```r
  taus_primary <- round(taus_primary, 10)
  taus_grid    <- round(taus_grid, 10)
  taus_all     <- sort(unique(c(taus_primary, taus_grid)))
  ```
- [ ] **Zero-mass shading.** All quantiles are fitted. Compute proportions at
  zero per exposure on the fitted sample in `extract_regression_effects()`;
  mark shared-floor cells with § in the ladder table; shade the floor and
  transition bands in the tau plot; put the per-group proportions in the
  caption. Then remove the censoring block from `fit_regression_model()`.

## Code: presentation and housekeeping

- [ ] **Tau plot intervals.** `R/build_regression_tau_plot.R`: the ribbon runs
  through both grid (delta) and primary (bootstrap) rows, so it switches method
  at the primary taus without a visual cue. Draw the ribbon from
  `tau_role == "grid"` rows and add `geom_pointrange()` for primary rows.
  Remove the stale "hollow points" comment.
- [ ] **Footnote wording.** `regression_group_dt` in `_targets.R`: "m3_comp
  substitutes..." should read "The vital sign components model substitutes...".
- [ ] **Formula docstring.** `R/build_regression_formula.R` mentions n = 272;
  update or remove.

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