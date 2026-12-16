#' Supplementary table of the ICD-10-AM infection code categories
#'
#' Lists the three-character categories used at pre-screening, where an
#' admission was retained only if one of these appeared in the primary or first
#' secondary diagnosis position. Descriptions are taken from the lookup as
#' supplied, with known typos corrected so the published table is clean without
#' editing the source file.
#'
#' @param lookup_dt audit_diags_lookup_dt, with `infection_code` and
#'   `infection_desc`
#'
#' @return flextable
build_infection_code_ft <- function(lookup_dt) {
  d <- data.table::as.data.table(lookup_dt)[,
    .(
      code = infection_code,
      description = as.character(infection_desc)
    )
  ]

  d[, description := sub("^Candiasis$", "Candidiasis", description)]
  data.table::setorder(d, code)

  ft <- flextable::flextable(d) |>
    flextable::set_header_labels(
      code = "ICD-10-AM category",
      description = "Description"
    ) |>
    flextable::add_footer_lines(paste(
      "Admissions were retained at pre-screening only if a code in one of",
      "these categories appeared in the primary or first secondary diagnosis",
      "position."
    )) |>
    flextable::bold(part = "header") |>
    flextable::autofit()

  ft
}
