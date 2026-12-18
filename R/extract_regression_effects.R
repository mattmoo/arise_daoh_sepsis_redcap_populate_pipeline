#' Extract exposure effects from a fitted model
#'
#' Two estimands are supported.
#'
#' `reference = "level"` gives average marginal contrasts against the first
#' factor level, via `avg_comparisons()`. Appropriate for a binary exposure
#' where one level is naturally the comparator.
#'
#' `reference = "population"` gives each group's standardised mean outcome as a
#' deviation from the population average, via `avg_predictions(by = exposure)`
#' with a custom hypothesis. Used for ethnicity so that no single group is
#' positioned as the standard against which others are measured. The population
#' average is weighted by group size; an unweighted mean of group means would
#' give a stratum of a dozen patients the same influence as one of a hundred and
#' thirty-six, reintroducing the equal-weighting problem that standardisation
#' over the observed covariate distribution is chosen to avoid. Contrasts
#' against this reference are correlated, since they share a comparator computed
#' from all groups. The group weights are fixed at their observed values and
#' are not re-estimated within the bootstrap.
#'
#' Both estimands are on the scale of the fitted model: days of DAOH for `lm`
#' (difference in means) and for `rq` (difference in the tau-th quantile). A
#' quantile contrast is a difference between group quantiles, not the effect on
#' patients sitting at that quantile.
#'
#' Inference
#' ---------
#' Specs whose `tau_role` is in `boot_roles` use a nonparametric bootstrap of
#' patients with percentile intervals. By default that is every spec, primary
#' and grid alike, so the intervals in tables, text and figures are all the
#' same kind. Setting `boot_roles = "primary"` restores the cheaper scheme in
#' which grid specs use the delta method with the covariance in `vcov_list`.
#' That matrix is bootstrapped for quantile regression because the analytic
#' version depends on a sparsity estimate that fails frequently with a
#' zero-inflated outcome; passing it in rather than letting marginaleffects
#' derive one prevents the silent loss of intervals that would follow.
#'
#' The bootstrap refits each quantile model many times, and quantreg warns
#' about non-unique solutions and non-positive sparsity on a large share of
#' refits with a heavily tied outcome. Those warnings are expected, so they are
#' muffled and counted in `rq_warnings_n` rather than flooding the run log.
#'
#' Unfittable specs, and fittable ones with no usable interval method, return a
#' single NA row carrying the spec metadata and the reason, so a tau grid plots
#' with gaps rather than silently omitting points a reader would assume were
#' never attempted.
#'
#' Zero mass
#' ---------
#' The proportion with zero DAOH is computed for each level of this exposure on
#' the sample actually fitted. `below_zero_mass` marks quantile specs at or
#' below the smallest group proportion, where every group's quantile is zero
#' and the contrast reflects the shared floor.
#'
#' @param model_list one element of the fitted model list
#' @param vcov_list matching element of the covariance list from
#'   `build_regression_vcov()`; used only for specs not bootstrapped
#' @param exposure exposure variable
#' @param reference "level" or "population"
#' @param boot_R bootstrap resamples; NULL disables the bootstrap entirely
#' @param boot_method passed to `marginaleffects::inferences()`
#' @param boot_roles tau roles that are bootstrapped; others use the delta
#'   method with `vcov_list`
#' @param conf_level interval coverage
#'
#' @return data.table of contrasts with spec metadata attached
extract_regression_effects <- function(
  model_list,
  vcov_list = NULL,
  exposure,
  reference = c("level", "population"),
  boot_R = 1000L,
  boot_method = "rsample",
  boot_roles = c("primary", "grid"),
  conf_level = 0.95
) {
  reference <- match.arg(reference)

  if (!exposure %chin% model_list$exposures) {
    return(data.table::data.table())
  }

  # Guard against a misaligned branch: the covariance must belong to this fit
  if (
    !is.null(vcov_list) && !identical(vcov_list$spec_id, model_list$spec_id)
  ) {
    stop(
      "extract_regression_effects: vcov spec_id '",
      vcov_list$spec_id,
      "' does not match model spec_id '",
      model_list$spec_id,
      "'"
    )
  }

  meta <- list(
    spec_id = model_list$spec_id,
    population_slug = model_list$population_slug,
    covariate_set = model_list$covariate_set,
    m3_form = model_list$m3_form,
    model_type = model_list$model_type,
    outcome = model_list$outcome,
    tau = model_list$tau,
    tau_role = model_list$tau_role,
    mediator_adjusted = model_list$mediator_adjusted,
    exposure = exposure,
    reference = reference,
    n = model_list$n,
    n_params = model_list$n_params,
    epp = model_list$epp,
    thin = model_list$thin,
    nonunique_solution = isTRUE(model_list$nonunique_solution),
    nonpositive_fis = isTRUE(model_list$nonpositive_fis),
    vcov_method = if (is.null(vcov_list)) {
      NA_character_
    } else {
      vcov_list$method
    },
    boot_R = NA_integer_,
    rq_warnings_n = 0L,
    estimable = model_list$estimable,
    reason = model_list$reason,
    p_zero_min = NA_real_,
    p_zero_max = NA_real_,
    p_zero_by_group = NA_character_,
    below_zero_mass = NA
  )

  na_row <- function(m) {
    data.table::as.data.table(c(
      list(
        contrast = NA_character_,
        estimate = NA_real_,
        conf_low = NA_real_,
        conf_high = NA_real_,
        inference = NA_character_
      ),
      m
    ))
  }

  if (!isTRUE(model_list$estimable)) {
    return(na_row(meta))
  }

  # Proportion at zero DAOH by level of this exposure, in the sample actually
  # fitted. floor() recovers the integer outcome from the dithered one. Both lm
  # and rq store their model frame in $model, response first.
  mf_fit <- model_list$fit$model
  p_by <- tapply(floor(mf_fit[[1]]) == 0, mf_fit[[exposure]], mean)
  p_by <- p_by[is.finite(p_by)]

  meta$p_zero_min <- min(p_by)
  meta$p_zero_max <- max(p_by)
  meta$p_zero_by_group <- paste(
    sprintf("%s %.0f%%", names(p_by), 100 * p_by),
    collapse = "; "
  )
  meta$below_zero_mass <- model_list$model_type == "rq" &&
    model_list$tau <= meta$p_zero_min

  use_boot <- !is.null(boot_R) && model_list$tau_role %in% boot_roles
  if (use_boot) {
    meta$boot_R <- as.integer(boot_R)
  }

  # Delta-method intervals need a usable covariance. Without one, report the
  # point estimate with no interval rather than letting marginaleffects fall
  # back to something undocumented.
  V <- if (!is.null(vcov_list) && isTRUE(vcov_list$available)) {
    vcov_list$vcov
  } else {
    NULL
  }

  if (!use_boot && is.null(V)) {
    meta$reason <- if (is.null(vcov_list)) {
      "no covariance supplied"
    } else {
      paste("covariance unavailable:", vcov_list$reason)
    }
  }

  # Expected quantreg warnings, raised on many bootstrap refits
  rq_warn_pattern <- "nonunique|non-unique|nonpositive fis|non-positive fis"
  rq_warn_n <- 0L

  res <- tryCatch(
    withCallingHandlers(
      {
        args <- list(model_list$fit, conf_level = conf_level)
        # Bootstrap replaces the covariance entirely, so asking for one only
        # produces a failed extraction attempt on every refit
        args$vcov <- if (use_boot) FALSE else V

        if (reference == "level") {
          args$variables <- exposure
          x <- do.call(marginaleffects::avg_comparisons, args)
        } else {
          # Each level's g-computed mean minus the size-weighted population mean
          tab <- prop.table(table(factor(mf_fit[[exposure]])))
          H <- diag(length(tab)) - matrix(tab, length(tab), length(tab))
          colnames(H) <- paste(names(tab), "vs population")

          args$variables <- exposure
          args$by <- exposure
          args$hypothesis <- H
          x <- do.call(marginaleffects::avg_predictions, args)
        }

        if (use_boot) {
          x <- marginaleffects::inferences(
            x,
            method = boot_method,
            R = boot_R
          )
        }
        x
      },
      warning = function(w) {
        if (grepl(rq_warn_pattern, conditionMessage(w), ignore.case = TRUE)) {
          rq_warn_n <<- rq_warn_n + 1L
          invokeRestart("muffleWarning")
        }
      }
    ),
    error = function(e) e
  )

  meta$rq_warnings_n <- rq_warn_n

  if (inherits(res, "error")) {
    meta$estimable <- FALSE
    meta$reason <- paste("effect extraction:", conditionMessage(res))
    return(na_row(meta))
  }

  out <- data.table::as.data.table(res)

  # Column names have shifted across marginaleffects versions
  if ("conf.low" %chin% names(out)) {
    data.table::setnames(out, "conf.low", "conf_low")
  }
  if ("conf.high" %chin% names(out)) {
    data.table::setnames(out, "conf.high", "conf_high")
  }
  # avg_predictions with a hypothesis returns `term`, avg_comparisons `contrast`
  if (!"contrast" %chin% names(out) && "term" %chin% names(out)) {
    out[, contrast := term]
  }

  out[,
    inference := data.table::fcase(
      use_boot    , paste0("bootstrap (", boot_R, ", percentile)") ,
      !is.null(V) , paste0("delta (", meta$vcov_method, ")")       ,
      default = "none"
    )
  ]

  # No covariance means no defensible interval
  if (!use_boot && is.null(V)) {
    out[, `:=`(conf_low = NA_real_, conf_high = NA_real_)]
  }

  for (nm in names(meta)) {
    data.table::set(out, j = nm, value = meta[[nm]])
  }

  out[]
}
