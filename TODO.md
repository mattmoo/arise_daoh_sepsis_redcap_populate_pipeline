- [ ] **Attach model data.** Add `marginaleffects::set_modeldata(fit, mf)` in
  `fit_regression_model()`; muffle rq nonunique/fis warnings in
  `extract_regression_effects()` (with a count) and around `modelsummary()`
  in `build_regression_coef_table()`. Before rerunning, save
  `regression_effect_dt`; after, confirm estimates match.
- [ ] **Inspect outputs.** Ladder tables: § cells and footer proportions.
  Tau plots: shading where the curves leave zero; caption proportions.