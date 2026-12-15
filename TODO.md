# TODO

Checked against commit `2398d0b` (18 Nov 2026). Grouped by whether the item
changes results.

## Code: changes results

- [ ] **Zero mass, no censoring.** All quantiles are fitted. Pass
  `below_zero_mass`, `p_zero_min` and `p_zero_max` through
  `extract_regression_effects()` meta so tables and the tau plot can mark
  quantiles at the floor; otherwise the 0.10 and 0.25 columns show near-zero
  contrasts with nothing to say why. Fill the "applies to tau up to" TODOs in
  methods.md from `regression_inventory_dt`.
- [ ] **Tau duplication.** `R/build_regression_spec_dt.R`: the rounding fix is
  half-applied. Delete the second line and round both inputs:
  ```r
  taus_primary <- round(taus_primary, 10)
  taus_grid    <- round(taus_grid, 10)
  taus_all     <- sort(unique(c(taus_primary, taus_grid)))
  ```
  At present 0.75 and 0.90 are fitted twice (one primary, one grid) under the
  same `spec_id`.
- [ ] **M3 condition onset.** `R/generate_comorbidity_score_dt.R` scores every
  NMDS diagnosis on the event. Either filter `moh_nmds_diag_dt` on the
  condition onset flag before scoring, or drop the restriction from methods.md.
  Check the flag is in the extract.

- [ ] **Shared dither.** Replace `R/generate_daoh_dt.R` (dither now U(0, 1)
  per patient) and set `regression_dither_method` to `"column"` in
  `_targets.R`.

## Code: presentation and housekeeping

- [ ] **Tau plot intervals.** `R/build_regression_tau_plot.R`: the ribbon runs
  through both grid (delta) and primary (bootstrap) rows, so it switches method
  at the primary taus without a visual cue. Draw the ribbon from
  `tau_role == "grid"` rows (plus primary rows' point estimates for continuity
  if wanted) and add `geom_pointrange()` / `geom_errorbar()` for primary rows.
  Remove the stale "hollow points" comment.
- [ ] **Ladder table n footer.** `R/build_regression_ladder_table.R` line 100:
  `paste(range(n_text), collapse = " to ")` should be `n_text`.
- [ ] **Footnote wording.** `regression_group_dt` in `_targets.R`: "m3_comp
  substitutes..." should read "The vital sign components model substitutes...".
- [ ] **renv.lock.** Missing `rsample` (needed by
  `inferences(method = "rsample")`) and `pwr` (used in
  `R/helpers/summary_plot_scales.R`). Run `renv::snapshot()`.
- [ ] **Formula docstring.** `R/build_regression_formula.R` mentions n = 272;
  update or remove.

## Decisions

- [ ] **M3**: retain as index-admission comorbidity, or seek a data amendment
  for prior NMDS events.
- [ ] **Population reference weights**: accept fixed observed weights in the
  bootstrap (as stated in methods), or re-estimate them per resample. The
  latter needs a custom statistic rather than a fixed hypothesis matrix.
- [ ] **Interaction estimand**: confirm with Peter that the DiD power curves go
  in the report as exploratory, and that `control_ratio = 1` is the right
  assumption.
- [ ] **ED disposition**: it's in the outcome table but listed as unavailable in
  limitations. Check completeness and fix one or the other.

## Numbers and checks for methods.md

- [ ] n for each population (from the attrition table).
- [ ] Tau censoring thresholds per population, after the censoring fix.
- [ ] Dither sensitivity: redraw `daoh_jittered` under 5 to 10 seeds, refit the
  primary exposure contrasts, and report the range.
- [ ] n with incomplete chart review.
- [ ] Confirm the source extract was defined by A41 only, and what the
  `audit_diags_lookup` infection code list contains.
- [ ] Confirm with the Ministry how `Dom_average_NZDep2023` was constructed.
- [ ] Code availability statement (repo URL or "on request").

## Infrastructure

- [ ] Network share writes failing with ENOSPC: with IT.