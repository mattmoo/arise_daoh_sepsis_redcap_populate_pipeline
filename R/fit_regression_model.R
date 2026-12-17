#' Fit one regression spec
#'
#' Failures are soft: an unfittable spec returns `fit = NULL` with
#' `estimable = FALSE` and a `reason`, rather than stopping. This is deliberate
#' because the tau grid includes quantiles that cannot be estimated in every
#' population, and a hard failure there would kill the whole branch instead of
#' leaving a gap in the plotted curve.
#'
#' The outcome is whatever the spec names. Quantile models use `daoh_jittered`,
#' dithered once per patient in generate_daoh_dt() so that every model sees the
#' same perturbation; linear models use `daoh`. No dithering happens here.
#'
#' Every quantile is fitted, including those at or below the proportion with
#' zero DAOH. Proportions at zero are computed per exposure, on the fitted
#' sample, in extract_regression_effects(), where the exposure is known.
#'
#' Two quantile-regression warnings are treated as flags rather than failures,
#' because both are expected with a heavily tied outcome and neither invalidates
#' the point estimate:
#'
#'   nonunique_solution  The rq objective has a flat region, so an interval of
#'                       solutions fits equally well and the reported one is a
#'                       vertex of that interval. Common with ties; the estimate
#'                       is still a valid tau-th regression quantile, but it is
#'                       not the only one.
#'   nonpositive_fis     Estimated sparsity (the density of the response at the
#'                       fitted quantile) came out non-positive for some
#'                       observations, so the local density estimate is
#'                       unreliable there. Affects standard errors and any
#'                       delta-method interval, not the coefficient itself.
#'                       Bootstrap inference sidesteps it.
#'
#' @param spec one row of build_regression_spec_dt()
#' @param dt data for this spec's population
#' @param min_n minimum usable sample after complete cases
#' @param min_epp minimum observations per parameter; below this the fit is
#'   returned but flagged thin
#'
#' @return list with fit (or NULL), spec fields, diagnostics and flags
fit_regression_model <- function(spec, dt, min_n = 20L, min_epp = 10) {
  stopifnot(nrow(spec) == 1L)

  out <- list(
    spec_id = spec$spec_id,
    population_slug = spec$population_slug,
    covariate_set = spec$covariate_set,
    m3_form = spec$m3_form,
    model_type = spec$model_type,
    tau = spec$tau,
    tau_role = spec$tau_role,
    mediator_adjusted = spec$mediator_adjusted,
    severity_form = spec$severity_form,
    exposures = unlist(spec$exposures, use.names = FALSE),
    outcome = spec$outcome,
    formula = NULL,
    n = NA_integer_,
    n_dropped = NA_integer_,
    n_params = NA_integer_,
    epp = NA_real_,
    thin = NA,
    nonunique_solution = FALSE,
    nonpositive_fis = FALSE,
    other_warnings = character(0),
    estimable = FALSE,
    reason = NA_character_,
    fit = NULL
  )

  f <- tryCatch(build_regression_formula(spec), error = function(e) NULL)
  if (is.null(f)) {
    out$reason <- "formula could not be built"
    return(out)
  }
  out$formula <- f

  # ---- model frame ---------------------------------------------------------
  d <- data.table::as.data.table(dt)
  vars <- intersect(all.vars(f), names(d))
  mf <- d[, vars, with = FALSE]
  keep <- stats::complete.cases(mf)
  out$n_dropped <- sum(!keep)
  mf <- mf[keep]
  out$n <- nrow(mf)

  if (nrow(mf) < min_n) {
    out$reason <- paste0("n = ", nrow(mf), " after complete cases")
    return(out)
  }

  # ---- fit, capturing rq's diagnostic warnings ----------------------------
  warn_msgs <- character(0)

  call <- switch(
    spec$model_type,
    lm = bquote(stats::lm(.(f), data = mf)),
    rq = bquote(quantreg::rq(.(f), tau = .(spec$tau), data = mf)),
    stop("Unknown model_type: ", spec$model_type)
  )

  fit <- tryCatch(
    withCallingHandlers(
      eval(call),
      warning = function(w) {
        warn_msgs <<- c(warn_msgs, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) e
  )

  if (inherits(fit, "error")) {
    out$reason <- conditionMessage(fit)
    out$other_warnings <- warn_msgs
    return(out)
  }

  # ---- classify the captured warnings -------------------------------------
  flag_pattern <- "nonunique|non-unique|nonpositive fis|non-positive fis"
  out$nonunique_solution <- any(grepl(
    "nonunique|non-unique",
    warn_msgs,
    ignore.case = TRUE
  ))
  out$nonpositive_fis <- any(grepl(
    "nonpositive fis|non-positive fis",
    warn_msgs,
    ignore.case = TRUE
  ))
  out$other_warnings <- unique(warn_msgs[
    !grepl(flag_pattern, warn_msgs, ignore.case = TRUE)
  ])

  cf <- stats::coef(fit)
  if (anyNA(cf)) {
    out$reason <- "rank deficient: aliased coefficients"
    return(out)
  }

  # marginaleffects needs the original columns (m3_score, not its rcs basis)
  # for counterfactual predictions and bootstrap refits. The fitting
  # environment does not survive serialisation by targets, so attach the
  # complete-case data explicitly.
  fit <- marginaleffects::set_modeldata(fit, mf)

  out$n_params <- length(cf)
  out$epp <- out$n / out$n_params
  out$thin <- out$epp < min_epp
  out$estimable <- TRUE
  out$fit <- fit
  out
}
