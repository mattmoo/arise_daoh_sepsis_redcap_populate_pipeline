#' Build a regression results table for a named set of models
#'
#' Rows are covariate sets in the order supplied; columns are the linear model
#' (mean difference) followed by each primary quantile. Cells carry the estimate
#' and its confidence interval.
#'
#' The rung set is passed explicitly rather than inferred, because the same
#' function serves three tables that differ only in which models they contain
#' and how they are captioned (main ladder, severity comparison, triage).
#'
#' Estimates from fits reporting a non-unique quantile regression solution are
#' marked with a dagger, and thin fits (few observations per parameter) with a
#' double dagger. Each symbol is explained in the footer only when it appears.
#'
#' @param effect_dt long effect table, filtered to primary taus
#' @param exposure_var exposure to tabulate
#' @param population population slug to tabulate
#' @param covariate_sets rung ids to include, in the order they should appear
#' @param covariate_set_labels named list mapping rung ids to descriptions
#' @param digits decimal places for estimates
#' @param footnote extra sentence appended to the table footer, used to carry
#'   the caveat specific to each table role
#'
#' @return list with `data` (wide data.table) and `flextable`
build_regression_ladder_table <- function(
  effect_dt,
  exposure_var,
  population,
  covariate_sets,
  covariate_set_labels = NULL,
  digits = 1L,
  footnote = NULL
) {
  d <- data.table::as.data.table(effect_dt)
  d <- d[
    exposure == exposure_var &
      population_slug == population &
      tau_role == "primary" &
      covariate_set %chin% covariate_sets
  ]

  if (!nrow(d)) {
    stop(
      "build_regression_ladder_table: no rows for ",
      exposure_var,
      " / ",
      population,
      " / ",
      paste(covariate_sets, collapse = ", ")
    )
  }

  fmt <- paste0("%.", digits, "f")

  d[, flag_nonunique := nonunique_solution %in% TRUE]
  d[, flag_thin := thin %in% TRUE]

  d[,
    cell := data.table::fifelse(
      estimable & !is.na(estimate),
      paste0(
        sprintf(fmt, estimate),
        data.table::fifelse(
          is.na(conf_low),
          "",
          paste0(
            " [",
            sprintf(fmt, conf_low),
            ", ",
            sprintf(fmt, conf_high),
            "]"
          )
        ),
        data.table::fifelse(flag_nonunique, " \u2020", ""),
        data.table::fifelse(flag_thin, " \u2021", "")
      ),
      "not estimable"
    )
  ]

  # Linear model first, then quantiles ascending. sprintf rather than format()
  # so every tau has two decimals and the labels sort correctly.
  d[,
    col := data.table::fifelse(
      model_type == "lm",
      "Mean difference",
      sprintf("\u03c4 = %.2f", tau)
    )
  ]
  col_order <- c(
    "Mean difference",
    unique(d[model_type == "rq"][order(tau), col])
  )

  # Row order follows the supplied vector, not the data or the alphabet
  rung_levels <- intersect(covariate_sets, unique(d$covariate_set))
  d[,
    model_label := factor(
      label_or_self(as.character(covariate_set), covariate_set_labels),
      levels = label_or_self(rung_levels, covariate_set_labels)
    )
  ]

  has_contrasts <- data.table::uniqueN(d$contrast) > 1L
  lhs <- if (has_contrasts) "contrast + model_label" else "model_label"

  if (
    anyDuplicated(
      d,
      by = c(if (has_contrasts) "contrast", "model_label", "col")
    )
  ) {
    stop(
      "build_regression_ladder_table: duplicate model/column rows for ",
      exposure_var,
      " / ",
      population
    )
  }

  wide <- data.table::dcast(
    d,
    stats::as.formula(paste(lhs, "~ col")),
    value.var = "cell"
  )
  data.table::setcolorder(
    wide,
    c(setdiff(names(wide), col_order), intersect(col_order, names(wide)))
  )

  n_used <- sort(unique(d[estimable == TRUE, n]))
  n_text <- if (!length(n_used)) {
    "not estimable"
  } else if (length(n_used) == 1L) {
    as.character(n_used)
  } else {
    paste(range(n_used), collapse = " to ")
  }

  footer <- paste0(
    "Values are the difference in days alive and out of hospital to 90 days, ",
    "with 95% confidence intervals. Estimates are average marginal contrasts ",
    "standardised over the observed covariate distribution.",
    if (any(d$flag_nonunique)) {
      " \u2020 Quantile regression solution was not unique."
    } else {
      ""
    },
    if (any(d$flag_thin)) {
      " \u2021 Fewer than ten observations per parameter; interpret with caution."
    } else {
      ""
    },
    " n = ",
    n_text,
    "."
  )
  if (!is.null(footnote)) {
    footer <- paste(footer, footnote)
  }

  ft <- flextable::flextable(wide) |>
    flextable::set_header_labels(
      model_label = "Model",
      contrast = "Comparison"
    ) |>
    flextable::add_footer_lines(footer)

  if (has_contrasts) {
    ft <- flextable::merge_v(ft, j = "contrast")
  }

  ft <- ft |>
    flextable::align(j = seq(2, ncol(wide)), align = "right", part = "all") |>
    flextable::bold(part = "header") |>
    flextable::autofit()

  list(
    data = wide[],
    flextable = ft,
    exposure = exposure_var,
    population_slug = population,
    covariate_sets = rung_levels
  )
}
