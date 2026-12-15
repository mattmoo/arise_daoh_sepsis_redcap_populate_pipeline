#' Derive DAOH and its components for each index event
#'
#' `daoh_jittered` is the dithered outcome used by every quantile regression
#' model. DAOH is integer-valued with a large point mass at zero, which makes the
#' rq objective degenerate. Following Machado and Santos Silva (2005), U(0, 1)
#' noise is added once per patient here, rather than at fit time, so that every
#' model (each tau, each ladder rung, each population) sees the same perturbation
#' and differences between models are not partly differences between dithers.
#'
#' The noise is right-sided and below 1, so distinct integer values never swap
#' order and floor(daoh_jittered) == daoh. This is equivalent to
#' quantreg::dither(daoh, type = "right", value = 1). The draw is seeded by
#' targets, so it is fixed across runs; a different seed would shift all quantile
#' models together, which is what the dither sensitivity check measures.
#'
#' @param index_event_dt index events with `index_event_id`, `PRIM_HCU` and
#'   `ed_presentation_date`
#' @param moh_patient_dt one row per master NHI with `dthdate`
#' @param hospitalisation_dt hospital events keyed on master NHI
#' @param daoh_limits two-element vector of window start and end days
#'
#' @return data.table, one row per index event
generate_daoh_dt <- function(
  index_event_dt,
  moh_patient_dt,
  hospitalisation_dt,
  daoh_limits
) {
  # Index events carry the supplied NHI; hospitalisations and DOD are keyed on
  # the MoH master NHI. They coincide in the current extract. If a merged NHI
  # ever appears among index events, DAOH would silently miss its admissions.
  unlinked <- setdiff(index_event_dt$PRIM_HCU, moh_patient_dt$PRIM_HCU)
  if (length(unlinked)) {
    stop(
      length(unlinked),
      " index event NHI(s) not found as a master NHI; ",
      "map supplied_nhi to PRIM_HCU via moh_cohort_dt before computing DAOH"
    )
  }

  index_event_dt <- data.table::as.data.table(index_event_dt)

  consolidated_hospitalisation_dt <- daohtools::consolidate.events(
    index.op.dt = index_event_dt,
    event.dt = hospitalisation_dt,
    patient.dt = moh_patient_dt,
    daoh.limits = daoh_limits,
    index.event.id.col.name = "index_event_id",
    index.event.date.col.name = "ed_presentation_date",
    patient.id.col.name = "PRIM_HCU",
    dod.col.name = "dthdate"
  )

  daoh_dt <- daohtools::calculate.daoh(
    index.op.dt = index_event_dt,
    patient.dt = moh_patient_dt,
    daoh.event.dt = consolidated_hospitalisation_dt,
    index.event.id.col.name = "index_event_id",
    patient.id.col.name = "PRIM_HCU",
    dod.col.name = "dthdate"
  )

  daoh_dt <- daoh_dt[, .(
    index_event_id,
    daoh_period_start = daoh.period.start,
    daoh_period_end = daoh.period.end,
    DOD = dthdate,
    dih = as.numeric(dih),
    dd = as.numeric(dd),
    daoh = as.numeric(daoh)
  )]

  daoh_dt[, dah := data.table::fifelse(dd > 0, 0, daoh)]

  # One draw per row in a fixed order, so the dither does not depend on how
  # calculate.daoh happens to sort its output.
  data.table::setorder(daoh_dt, index_event_id)
  daoh_dt[, daoh_jittered := daoh + stats::runif(.N, min = 0, max = 1)]

  stopifnot(daoh_dt[!is.na(daoh), all(floor(daoh_jittered) == daoh)])

  daoh_dt[]
}
