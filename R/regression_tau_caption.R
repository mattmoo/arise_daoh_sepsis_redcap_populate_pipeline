#' Caption for effect-versus-tau figures
#'
#' A caption is a label, so it is supplied at the output stage alongside the
#' scales rather than set inside the plotting function. `labs()` returns an
#' object that can be added to a plot in the same way a scale can, so it travels
#' in the same list.
#'
#' The text records what a reader cannot recover from the figure itself: which
#' marks carry which kind of interval, what the shaded regions are, what the rug
#' marks at the foot represent, and the proportion of each group with no days at
#' home, which is what the shading is drawn from. The final sentence guards
#' against the most common misreading of quantile regression.
#'
#' The proportions at zero differ slightly between models because each is a
#' complete-case fit. Those of the first panel (the first model in the figure,
#' usually the unadjusted one with the largest sample) are quoted.
#'
#' @param p_zero the `p_zero` element returned by build_regression_tau_plot();
#'   NULL omits the proportions
#' @param extra additional sentence appended, for figure-specific caveats
#'
#' @return a ggplot2 `labs()` object
regression_tau_caption <- function(p_zero = NULL, extra = NULL) {
  txt <- paste(
    "Points with bars mark the quantiles reported in tables, with bootstrap",
    "intervals; the shaded band along the curve is a delta-method interval",
    "from a bootstrapped covariance matrix and shows the shape of the effect",
    "only. Dashed line and horizontal band are the linear model estimate of",
    "the difference in means. Dark shading: every group's quantile is zero.",
    "Light shading: one group has left zero and another has not. Rug marks:",
    "quantiles that could not be estimated.",
    "A quantile contrast is a difference in the conditional quantile of DAOH,",
    "holding covariates fixed; it is not the effect on patients at that",
    "quantile."
  )

  if (!is.null(p_zero) && nrow(p_zero)) {
    first <- data.table::as.data.table(p_zero)[order(covariate_set)][1]
    txt <- paste0(
      txt,
      " Proportion with zero DAOH90: ",
      first$p_zero_by_group,
      "."
    )
  }

  if (!is.null(extra)) {
    txt <- paste(txt, extra)
  }

  ggplot2::labs(caption = txt)
}
