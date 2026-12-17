# Needed for Java to read input XLSX
options(java.parameters = c("-XX:+UseConcMarkSweepGC", "-Xmx16192m"))
Sys.setenv(TZ = "Pacific/Auckland") # all timestamps are NZ local; don't depend on the machine
Sys.setlocale("LC_TIME", "C") # English month abbreviations for NNPAC's %b

library(targets)
library(tarchetypes)
library(conflicted)
library(dotenv)
library(crew)
# R.utils::sourceDirectory('R')

lapply(
  FUN = source,
  X = list.files(
    path = 'R',
    pattern = '*\\.R$',
    full.names = TRUE,
    recursive = TRUE
  )
)
options(tidyverse.quiet = TRUE)


package_list <- c(
  "data.table",
  # "icd10amachi",
  "REDCapR",
  "lubridate",
  "ggplot2",
  "gtsummary",
  "fst",
  "rms",
  # "readxl",
  "xlsx",
  "openxlsx",
  "assertthat",
  "stringr",
  "httr2",
  "keyring",
  "flextable",
  "writexl",
  "cohortflow",
  "healthcodingnz",
  "daohtools",
  "forcats",
  "scales",
  "RColorBrewer",
  "marginaleffects",
  "rsample",
  "pwr",
  "modelsummary",
  "broom"
  # "xlsx"
)
# new.packages <- package_list[!(package_list %in% installed.packages()[,"Package"])]
# if(length(new.packages)) install.packages(new.packages)

tar_option_set(
  # use_crew = TRUE,
  controller = crew_controller_local(workers = 3, seconds_idle = 30),
  storage = "worker",
  retrieval = "worker",
  memory = "transient",
  garbage_collection = TRUE,
  error = 'continue',
  packages = package_list
)

data.table::setDTthreads(threads = 7)

conflicts_prefer(lubridate::year)

## tar_plan supports drake-style targets and also tar_target()
tar_plan(
  tar_target(
    redcap_uri,
    'https://redcap.fmhs.auckland.ac.nz/api/'
  ),
  tar_target(
    daoh_limits,
    c(0, 89)
  ),
  tar_target(
    global_initialisation_vector_raw,
    charToRaw('ngatirangiwewehi')
  ),
  # DAOH bootstrapping parameters
  tar_target(boot_R, 10000L),
  tar_target(boot_conf, 0.95),

  tar_target(
    nhi_encryption_fn,
    function(
      x,
      key = keyring::key_get("GLOBAL_NHI_ENCRYPT_KEY", keyring = 'arise')
    ) {
      aes_encrypt_vector(x, global_initialisation_vector_raw, key = key)
    }
  ),

  tar_target(
    nhi_decryption_fn,
    function(
      x,
      key = keyring::key_get("GLOBAL_NHI_ENCRYPT_KEY", keyring = 'arise')
    ) {
      aes_decrypt_vector(x, global_initialisation_vector_raw, key = key)
    }
  ),

  tar_target(
    label_list,
    list(
      # identifiers
      pms_unique_identifier = "PMS unique identifier",
      PRIM_HCU = "Encrypted NHI",
      index_event_id = "Index event ID",
      record_id = "Record ID",
      nmds_event_id = "NMDS event ID",
      nnpac_event_id = "NNPAC event ID",

      # cohort
      icd_code = "ICD code",
      arise_eligible = "ARISE eligible",

      # demographics
      age_years = "Age (years)",
      gender = "Gender",
      ethnicity_priority = "Ethnicity (priority)",
      priority.ethnicity.code.L1 = "Ethnicity (L1, priority) code",
      priority.ethnicity.desc.L1 = "Ethnicity (L1, priority)",
      priority.ethnicity.desc.L2 = "Ethnicity (L2, priority)",
      DOM = "Domicile code",
      nzdep_decile = "NZDep2023 decile",
      nzdep2023_decile = "NZDep2023 decile",
      nzdep2023 = "NZDep2023 decile",
      nzdep2023_quintile = "NZDep2023 quintile",
      nzdep2023_int = "NZDep2023 decile",
      nzdep2023_quintile_int = "NZDep2023 quintile",
      maori = "Ethnicity (Māori/non-Māori)",

      # hospital event
      admit_datetime = "Hospital admission date/time",
      discharge_datetime = "Hospital discharge date/time",
      ed_discharge_datetime = "Hospital discharge date/time (ED extract)",

      # ED presentation
      ed_presentation_datetime = "ED arrival date/time",
      ed_presentation_date = "ED arrival date",
      ed_triage_datetime = "ED triage date/time",
      snomed_cpc = "SNOMED chief presenting complaint",
      triage_category = "Triage category",

      # severity
      m3_score = "M3",
      news = "National Early Warning Score (NEWS)",
      highest_ews = "Highest EWS in ED",
      time_highest_ews = "Time of highest EWS",
      first_sbp = "First systolic blood pressure",
      first_dbp = "First diastolic blood pressure",
      lowest_sbp = "Lowest systolic blood pressure",
      first_heart_rate = "First heart rate in ED",
      first_resp_rate = "First respiratory rate in ED",
      first_temperature = "First temperature in ED",
      first_spo2 = "First SpO2 in ED",
      first_spo2_on_oxygen = "First SpO2 recorded on oxygen",
      first_avpu = "First AVPU in ED",
      first_gcs = "First Glasgow Coma Scale in ED",
      first_lactate = "First lactate in ED",
      max6hr_lactate_result = "Highest lactate within 6 hours",
      highest_lactate_6h_reading = "Highest lactate within 6 hours",
      triage_category_model = "Triage category (3 and 4 combined)",
      first_avpu_alert = "First AVPU in ED (alert vs not alert)",

      # infection
      infection_desc = "Infection description",
      primary_infection_site = "Primary site of infection",
      primary_growth_species = "Primary growth cultured",
      primary_growth_spec_other = "Primary growth cultured (specify)",

      # treatments
      iv_fluids_vol_before = "IV fluids before arrival (ml)",
      iv_fluids_vol_ed = "IV fluids in ED (ml)",
      first_antibiotic_datetime = "First antibiotic administration date/time",
      first_antibiotic = "First antibiotic administered",
      first_antibiotic_grp = "First antibiotic administered",
      first_antibiotic_roa = "First antibiotic route of administration",
      first_antibiotics_appropriate = "First antibiotics were appropriate",
      first_appropriate_abx_datetime = "First appropriate antibiotic date/time",
      time_to_first_abx = "Minutes to first antibiotics",
      time_to_first_approp_abx = "Minutes to first appropriate antibiotics",
      primary_vasopressor_bolus = "Vasopressor IV bolus product",
      primary_vasopressor_infusion = "Vasopressor IV infusion product",
      primary_vasopressor_roa = "Vasopressor route of administration",

      # outcomes
      ed_disposition = "ED disposition",
      nmds_event_end_type = "NMDS event end type",
      nnpac_event_end_type = "NNPAC event end type",
      DOD = "Date of death",
      mort_in_hospital = "Mortality (In-hospital)",
      mort.30.day = "Mortality (30-day)",
      mort.90.day = "Mortality (90-day)",
      daoh_period_start = "DAOH period start",
      daoh_period_end = "DAOH period end",
      dih = "Days in hospital",
      dah = 'Days at home',
      dd = "Days dead",
      daoh = "Days alive and out of hospital (90)",
      daoh_jittered = "DAOH90 (jittered)"
    )
  ),

  tar_target(
    landscape_ft_prop_section,
    officer::prop_section(
      page_size = officer::page_size(
        width = 8.27,
        height = 11.69,
        orient = "landscape"
      ),
      page_margins = officer::page_mar(
        top = 0.75,
        bottom = 0.75,
        left = 0.75,
        right = 0.75,
        header = 0.3,
        footer = 0.3,
        gutter = 0
      )
    )
  ),

  tar_target(table_docx_font_size, 10),
  tar_target(table_docx_width_in, 10.19), # A4 landscape (11.69) less margins

  tar_target(
    input_data_directory_path,
    '//files.auckland.ac.nz/research/resmed202400055-daoh-sepsis-data/data/raw'
    # 'data/raw'
  ),
  tar_target(
    lookup_directory_path,
    '//files.auckland.ac.nz/research/resmed202400055-daoh-sepsis-data/data/lookup'
    # 'data/lookup'
  ),

  tar_target(
    moh_input_data_directory_path,
    file.path(input_data_directory_path, 'moh')
  ),
  tar_target(
    moh_cohort_file_path,
    file.path(moh_input_data_directory_path, 'MOH-DataServices_mis5359.txt'),
    format = 'file'
  ),
  tar_target(
    moh_nmds_events_txt_file_path,
    file.path(
      moh_input_data_directory_path,
      'MOH-DataServices_pus11613_events.txt'
    ),
    format = 'file'
  ),
  tar_target(
    moh_nmds_diags_txt_file_path,
    file.path(
      moh_input_data_directory_path,
      'MOH-DataServices_pus11613_diags.txt'
    ),
    format = 'file'
  ),
  tar_target(
    moh_nnpac_events_txt_file_path,
    file.path(
      moh_input_data_directory_path,
      'MOH-DataServices_prs0682_events.txt'
    ),
    format = 'file'
  ),
  tar_target(
    moh_nnpac_diags_txt_file_path,
    file.path(
      moh_input_data_directory_path,
      'MOH-DataServices_prs0682_diags.txt'
    ),
    format = 'file'
  ),

  # Output files
  tar_target(
    output_directory_path,
    '//files.auckland.ac.nz/research/resmed202400055-daoh-sepsis-data/output'
    # 'data/lookup'
  ),
  tar_target(
    table_output_directory_path,
    file.path(output_directory_path, 'tables')
  ),

  # There are two ADHB files to load, one of them has lactate results in a
  # separate worksheet, but the other has the sepsis events with triage and
  # discharge times.
  tar_target(
    adhb_input_data_directory_path,
    file.path(input_data_directory_path, 'adhb')
  ),
  tar_target(
    adhb_sepsis_event_xlsx_file_path,
    file.path(
      adhb_input_data_directory_path,
      'Sepsis_Audit V2 extract TTT inpatient data warehouse 18 Jan 2023_datetime presentation sepsis code.xlsx'
    ),
    format = 'file'
  ),
  tar_target(
    adhb_sepsis_lactate_xlsx_file_path,
    file.path(
      adhb_input_data_directory_path,
      'Sepsis_Audit V2 extract TTT inpatient data warehouse 18 Jan 2023_NHIs with Lactate results 23 Jan.xlsx'
    ),
    format = 'file'
  ),

  # Codes from the audit spreadsheet
  tar_target(
    audit_diags_lookup_path,
    file.path(lookup_directory_path, "audit_diags.csv"),
    format = "file"
  ),
  tar_target(
    audit_diags_lookup_dt,
    data.table::fread(audit_diags_lookup_path)[,
      infection_desc := factor(infection_desc)
    ]
  ),

  # Ethnicity lookup tables
  tar_target(
    ethnicity_lookup_data_path,
    file.path(lookup_directory_path, "ethnicityMergeDT1-20190731.csv"),
    format = "file"
  ),
  # Lookup for facilities
  tar_target(
    facilities_lookup_data_path,
    file.path(lookup_directory_path, "facilities20180501.csv"),
    format = "file"
  ),
  tar_target(
    event_end_type_lookup_xls_path,
    file.path(lookup_directory_path, "copy_of_event-end-type_01.xls"),
    format = "file"
  ),
  tar_target(
    admission_type_lookup_xls_path,
    file.path(lookup_directory_path, "admission-type.xls"),
    format = "file"
  ),
  tar_target(
    admission_source_lookup_xls_path,
    file.path(lookup_directory_path, "admission-source.xls"),
    format = "file"
  ),
  tar_target(
    hlthspec_lookup_xls_path,
    file.path(
      lookup_directory_path,
      "health_specialty_code_table_july_2020.xls"
    ),
    format = "file"
  ),
  tar_target(
    nzdep2023_dom_lookup_txt_path,
    file.path(lookup_directory_path, "NZDep2023_WgtAvDom-text.txt"),
    format = "file"
  ),
  tar_target(
    priority_ethnicity_lookup_dt,
    generate_priority_ethnicity_lookup_dt(
      ethnicity_lookup_data_path
    )
  ),
  tar_target(
    event_end_type_lookup_dt,
    as.data.table(readxl::read_xls(event_end_type_lookup_xls_path))[, .(
      END_TYPE = factor(`Event End Type code`),
      END_TYPE_DESC = factor(Description)
    )]
  ),
  tar_target(
    admission_type_lookup_dt,
    as.data.table(readxl::read_xls(admission_type_lookup_xls_path))[, .(
      ADM_TYPE = factor(`Admission Type code`),
      ADM_TYPE_DESC = factor(Description)
    )],
  ),
  tar_target(
    admission_source_lookup_dt,
    as.data.table(readxl::read_xls(admission_source_lookup_xls_path))[, .(
      ADM_SRC = factor(`Admission Source Code`),
      ADM_SRC_DESC = factor(Description)
    )],
  ),
  tar_target(
    hlthspec_lookup_dt,
    as.data.table(readxl::read_xls(hlthspec_lookup_xls_path))[, .(
      HLTHSPEC = factor(`Health Specialty Code`),
      HLTHSPEC_DESC = factor(Description)
    )],
  ),
  tar_target(
    nzdep2023_dom_lookup_dt,
    data.table::fread(nzdep2023_dom_lookup_txt_path)
  ),

  tar_target(
    adhb_sepsis_cohort1_raw_dt,
    load_adhb_sepsis_cohort_raw_dt(
      adhb_sepsis_lactate_xlsx_file_path,
      xlsx_pwd = keyring::key_get("ADHB_XLSX_LACTATE", keyring = 'arise'),
      nhi_encryption_fn,
      colIndex = 1:7
      # colClasses = c(
      #   Admit.Date.Time = 'POSIXct',
      #   Event.ID = 'character'
      # )
    ),
    format = 'fst_dt'
  ),
  tar_target(
    adhb_sepsis_cohort2_raw_dt,
    load_adhb_sepsis_cohort_raw_dt(
      adhb_sepsis_event_xlsx_file_path,
      xlsx_pwd = keyring::key_get("ADHB_XLSX_LACTATE", keyring = 'arise'),
      nhi_encryption_fn
      # colClasses = c(
      #   Admit.Date.Time = 'POSIXct',
      #   Triage.Date.Time = 'POSIXct',
      #   Discharge.Date.Time = 'POSIXct'
      # )
    ),
    format = 'fst_dt'
  ),
  tar_target(
    adhb_sepsis_lactate_results_raw_dt,
    load_adhb_sepsis_lactate_results_raw_dt(
      adhb_sepsis_lactate_xlsx_file_path,
      xlsx_pwd = keyring::key_get("ADHB_XLSX_LACTATE", keyring = 'arise'),
      nhi_encryption_fn
      # colClasses = c(
      #   REQUESTEDDATE = 'POSIXct',
      #   SPECIMENCOLLECTEDDATE = 'POSIXct',
      #   RECEIVEDDATE = 'POSIXct'
      # )
      # colClasses=NA
    ),
    format = 'fst_dt'
  ),

  tar_target(
    adhb_sepsis_cohort_dt,
    generate_adhb_sepsis_cohort_dt(
      adhb_sepsis_cohort1_raw_dt,
      adhb_sepsis_cohort2_raw_dt
    ),
    format = 'fst_dt'
  ),
  tar_target(
    adhb_sepsis_lactate_results_dt,
    clean_adhb_sepsis_lactate_results_dt(
      adhb_sepsis_lactate_results_raw_dt
    ),
    format = 'fst_dt'
  ),

  tar_target(
    adhb_patient_dt,
    unique(adhb_sepsis_cohort_dt[, .(NHI)])
  ),
  tar_target(
    adhb_event_dt,
    unique(adhb_sepsis_cohort_dt[, .(
      PMS_UNIQUE_IDENTIFIER = Event.ID,
      NHI,
      Admit.Date.Time,
      Triage.Date.Time,
      Discharge.Date.Time,
      FACILITY = 3260,
      AGENCY = 1022
    )])
  ),
  tar_target(
    adhb_diag_dt,
    generate_adhb_diag_dt(
      adhb_sepsis_cohort_dt,
      audit_diags_lookup_dt
    )
  ),

  # MOH data
  tar_target(
    moh_cohort_raw_dt,
    data.table::fread(
      input = moh_cohort_file_path
    )[, supplied_nhi := nhi_encryption_fn(supplied_nhi)][,
      PRIM_HCU := nhi_encryption_fn(PRIM_HCU)
    ],
  ),
  tar_target(
    moh_nmds_diag_raw_dt,
    data.table::fread(
      input = moh_nmds_diags_txt_file_path
    ),
    format = 'fst_dt'
  ),
  tar_target(
    moh_nmds_event_raw_dt,
    data.table::fread(
      input = moh_nmds_events_txt_file_path
    )[, supplied_nhi := nhi_encryption_fn(supplied_nhi)][,
      PRIM_HCU := nhi_encryption_fn(PRIM_HCU)
    ],
    format = 'fst_dt'
  ),
  tar_target(
    moh_nnpac_diag_raw_dt,
    data.table::fread(
      input = moh_nnpac_diags_txt_file_path
    ),
    format = 'fst_dt'
  ),
  tar_target(
    moh_nnpac_event_raw_dt,
    data.table::fread(
      input = moh_nnpac_events_txt_file_path
    )[, supplied_nhi := nhi_encryption_fn(supplied_nhi)][,
      PRIM_HCU := nhi_encryption_fn(PRIM_HCU)
    ],
    format = 'fst_dt'
  ),

  tar_target(
    moh_cohort_dt,
    clean_moh_cohort_dt(
      moh_cohort_raw_dt,
      priority_ethnicity_lookup_dt,
      nzdep2023_dom_lookup_dt
    ),
    format = 'fst_dt'
  ),
  tar_target(
    moh_nnpac_event_dt,
    clean_moh_nnpac_event_dt(
      moh_nnpac_event_raw_dt,
      event_end_type_lookup_dt
    ),
    format = 'fst_dt'
  ),
  tar_target(
    moh_nmds_event_dt,
    clean_moh_nmds_event_dt(
      moh_nmds_event_raw_dt,
      event_end_type_lookup_dt,
      admission_type_lookup_dt,
      admission_source_lookup_dt,
      hlthspec_lookup_dt
    ),
    format = 'fst_dt'
  ),

  tar_target(
    moh_nmds_diag_dt,
    copy(moh_nmds_diag_raw_dt)
  ),

  # Get the lactate results within six hours of each admission per patient.
  tar_target(
    adhb_event_lactate_results_dt,
    generate_adhb_event_lactate_results_dt(
      adhb_event_dt,
      adhb_sepsis_lactate_results_dt,
      time_window = hours(6)
    )
  ),
  tar_target(
    first_lactate_dt,
    adhb_event_lactate_results_dt[
      order(Sample_time, -Result),
      .SD[1],
      by = PMS_UNIQUE_IDENTIFIER
    ]
  ),
  tar_target(
    max_lactate_dt,
    adhb_event_lactate_results_dt[,
      .SD[Result == max(Result)][1],
      by = PMS_UNIQUE_IDENTIFIER
    ]
  ),
  tar_target(
    adhb_infection_dt,
    generate_adhb_infection_dt(
      adhb_diag_dt
    )
  ),

  # Export table for REDCap
  tar_target(
    ed_event_dt,
    generate_ed_event_dt(
      adhb_event_dt,
      moh_cohort_dt,
      moh_nmds_event_dt,
      moh_nnpac_event_dt,
      adhb_infection_dt,
      first_lactate_dt,
      max_lactate_dt,
      recap_datetime_fmt = "%Y-%m-%d %H:%M"
    )
  ),

  tar_target(
    arise_eligibility_dt,
    generate_arise_eligibility_dt(
      ed_event_dt
    )
  ),

  tar_target(
    redcap_export_dt,
    generate_redcap_export_dt(
      ed_event_dt,
      arise_eligibility_dt
    )
  ),

  tar_target(
    comorbidity_score_dt,
    generate_comorbidity_score_dt(
      diag.dt = moh_nmds_diag_dt
    )
  ),

  # Don't uncomment this!
  # Was used to export to REDCap
  # tar_target(
  #   export_to_redcap_result_list,
  #   export_to_redcap(
  #     redcap_export_dt,
  #     nhi_decryption_fn
  #   )
  # )

  # Pull redcap metadata.
  tar_target(
    redcap_metadata_dt,
    pull_redcap_metadata(
      redcap_uri = redcap_uri,
      token = keyring::key_get("REDCAP_API", keyring = 'arise')
    )
  ),

  # Pull data and apply metadata.
  tar_target(
    redcap_data_dt,
    pull_redcap_data(
      redcap_uri = redcap_uri,
      token = keyring::key_get("REDCAP_API", keyring = 'arise'),
      redcap_metadata_dt
    )
  ),

  # Get index events for analysis
  tar_target(
    index_event_dt,
    merge(
      redcap_export_dt[, .(
        index_event_id = .I,
        PRIM_HCU = nhi,
        nmds_event_id,
        pms_unique_identifier,
        ed_presentation_datetime,
        ed_presentation_date = as.IDate(ed_presentation_datetime)
      )],
      redcap_data_dt[, .(record_id, pms_unique_identifier)],
      by = 'pms_unique_identifier',
      all = TRUE
    )
  ),

  # Variables for assessing eligibility.
  tar_target(
    eligibility_dt,
    generate_eligibility_dt(
      index_event_dt,
      arise_eligibility_dt,
      moh_cohort_dt,
      redcap_data_dt,
      first_lactate_dt,
      max_lactate_dt
    )
  ),

  tar_target(
    initial_criteria_obj,
    cf_criteria() |>
      exclude(
        ~ has_nmds_record == FALSE,
        label = "Not admitted (no NMDS event)",
        reason = "not admitted",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ age_years < 18,
        label = "Age < 18",
        reason = "aged under 18",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ not_transfer == FALSE,
        label = "Transfer",
        reason = "inter-hospital transfer",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ has_lactate == FALSE,
        label = "No lactate recorded",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ max6hr_lactate_result < 2.0,
        label = "All lactate within 6 hours <2mmol/L",
        reason = "lactate below 2.0 mmol/L throughout the first six hours",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ infection_code == FALSE,
        label = "Admission has no infection diagnostic code",
        reason = "no infection diagnosis code",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ infection_code_first_two == FALSE,
        label = "Infection code is not primary or secondary",
        reason = "infection code not in the primary or first secondary position",
        category = "Pre-screen"
      ) |>
      exclude(
        ~ infection %ilike% "Transfer",
        label = "Hospital transfer",
        reason = "inter-hospital transfer not identified electronically",
        category = "Records screen"
      ) |>
      exclude(
        ~ infection == "Not ED Visit",
        label = "Not ED visit",
        reason = "not an ED presentation",
        category = "Records screen"
      ) |>
      exclude(
        ~ is.na(infection) |
          infection == "Not Available" |
          infection == "Not recorded",
        label = "Suspected infection unknown",
        category = "Records screen"
      ) |>
      exclude(
        ~ infection == "Not Infection",
        label = "No suspected infection",
        category = "Records screen"
      ) |>
      exclude(
        ~ bp90_fluid_6hr == "No",
        label = "BP>=90mmHg after 1L fluid",
        reason = "systolic BP never below 90 mmHg after 1 L of fluid",
        category = "Records screen"
      ) |>
      select_within(
        by = "PRIM_HCU",
        ~ seq_along(ed_presentation_datetime) ==
          which.min(ed_presentation_datetime),
        label = "Not first eligible presentation",
        reason = "later presentation by the same patient",
        category = "Repeat presentations"
      )
  ),

  tar_target(
    arise_criteria_obj,
    initial_criteria_obj |>
      exclude(
        ~ arise_exclusion == "Hypotension not due to sepsis",
        label = "Hypotension not due to sepsis",
        category = "ARISE criteria"
      ) |>
      exclude(
        ~ arise_exclusion == "Requirement for immediate surgery",
        label = "Requirement for immediate surgery",
        category = "ARISE criteria"
      ) |>
      exclude(
        ~ arise_exclusion ==
          "Severe CHF/ESRF/other comorbidity precluding fluids or vasopressor",
        label = "Comorbidity precluding fluids or vasopressor",
        reason = "comorbidity precluding fluids or vasopressors",
        category = "ARISE criteria"
      ) |>
      exclude(
        ~ arise_exclusion == "DKA/severe gastro needing high fluid volumes",
        label = "DKA/severe gastro needing high fluid volumes",
        reason = paste(
          "diabetic ketoacidosis or severe gastroenteritis requiring",
          "large fluid volumes"
        ),
        category = "ARISE criteria"
      ) |>
      exclude(
        ~ arise_exclusion == "Ceiling of care not for ICU",
        label = "Ceiling of care not for ICU",
        reason = "ceiling of care excluding ICU",
        category = "ARISE criteria"
      ) |>
      exclude(
        ~ arise_exclusion == "Death imminent/inevitable",
        label = "Death imminent/inevitable",
        reason = "imminent or inevitable death",
        category = "ARISE criteria"
      ) |>
      exclude(
        ~ arise_exclusion ==
          "Underlying disease with death likely in < 90 days",
        label = "Underlying disease with death likely in < 90 days",
        reason = "underlying disease with death likely within 90 days",
        category = "ARISE criteria"
      )
  ),

  tar_target(
    initial_cohortflow_obj,
    apply_criteria(
      eligibility_dt,
      initial_criteria_obj
    )
  ),

  tar_target(
    cohortflow_obj,
    apply_criteria(
      eligibility_dt,
      arise_criteria_obj
    )
  ),

  tar_target(
    attr_tbl,
    as_attrition_tibble(cohortflow_obj)
  ),
  tar_target(
    attrition_ft,
    as_attrition_table(cohortflow_obj, backend = "flextable")
  ),
  tar_target(
    attrition_table_docx_file,
    write_table(
      table = attrition_ft,
      filename = "eligibility_criteria.docx",
      path = file.path(table_output_directory_path, "cohort")
    ),
    format = "file"
  ),
  tar_target(
    attrition_narrative,
    as.character(as_narrative(
      cohortflow_obj,
      assessed_label = "identified by the audit search and screened electronically",
      unit = "presentations",
      leaving = "all",
      stage_labels = c(
        "Records screen" = "At records screening",
        "ARISE criteria" = "Against the ARISE FLUIDS criteria"
      ),
      leaving_labels = c(
        "Repeat presentations" = "patients with severe sepsis",
        "ARISE criteria" = "ARISE-eligible patients"
      ),
      final_sentence = FALSE
    ))
  ),
  tar_target(
    attrition_narrative_file,
    {
      f <- file.path(table_output_directory_path, "attrition_narrative.md")
      writeLines(attrition_narrative, f)
      f
    },
    format = "file"
  ),

  # Calculate DAOH
  tar_target(
    hospitalisation_dt,
    generate_hospitalisation_dt(
      moh_nmds_event_dt,
      moh_cohort_dt
    )
  ),
  tar_target(
    daoh_dt,
    generate_daoh_dt(
      index_event_dt = index_event_dt,
      moh_patient_dt = moh_cohort_dt,
      hospitalisation_dt,
      daoh_limits
    )
  ),
  # Calculate mortality.
  tar_target(
    mortality_dt,
    daoh_dt[, .(
      index_event_id,
      mort.30.day = !is.na(DOD) &
        (as.numeric(interval(daoh_period_start, DOD) / days(1)) <= 30),
      mort.90.day = !is.na(DOD) &
        (as.numeric(interval(daoh_period_start, DOD) / days(1)) <= 90)
    )]
  ),

  tar_target(
    analysis_dt,
    generate_analysis_dt(
      eligible_event_dt = as.data.table(cohort(initial_cohortflow_obj))[, .(
        pms_unique_identifier
      )],
      arise_eligible_event_dt = as.data.table(cohort(cohortflow_obj))[, .(
        pms_unique_identifier
      )],
      index_event_dt,
      ed_event_dt,
      moh_cohort_dt,
      moh_nmds_event_dt,
      mortality_dt,
      daoh_dt,
      priority_ethnicity_lookup_dt,
      audit_diags_lookup_dt,
      redcap_data_dt,
      comorbidity_score_dt
    )
  ),

  # ==========================================================================
  # Summary tables
  #
  # Branched over the cross of population (from cohortflow) and stratification
  # variable. Each branch carries population / by_var / table_family as
  # separate fields so it is uniquely identifiable after collection.
  #
  # Output: <output>/tables/<population_slug>/<family>_by_<by_var_slug>.docx
  # ==========================================================================

  # ---- populations, taken from the cohortflow objects ----------------------
  tar_target(
    table_population_list,
    list(
      all_sepsis = initial_cohortflow_obj,
      arise_eligible = cohortflow_obj
    ),
    iteration = "list"
  ),

  tar_target(
    table_population_dt,
    data.table(
      population_slug = c("all_sepsis", "arise_eligible"),
      population_label = c("All severe sepsis", "ARISE eligible")
    )
  ),

  tar_target(
    table_population_data_list,
    analysis_dt[
      pms_unique_identifier %chin%
        as.data.table(cohort(table_population_list))$pms_unique_identifier
    ],
    pattern = map(table_population_list),
    iteration = "list"
  ),

  # ---- stratification variables --------------------------------------------
  tar_target(
    table_by_dt,
    data.table(
      by_var = c("arise_eligible", "priority.ethnicity.desc.L1", "maori"),
      by_slug = c("arise_eligibility", "ethnicity", "maori")
    )
  ),

  # ---- branch specification -------------------------------------------------
  # One row per (population, stratification). Stratifying by ARISE eligibility
  # within the ARISE-eligible cohort would leave a single level, so drop it.
  tar_target(
    table_spec_dt,
    CJ(
      pop_i = table_population_dt[, .I],
      by_i = table_by_dt[, .I],
      sorted = FALSE
    )[,
      `:=`(
        population_slug = table_population_dt$population_slug[pop_i],
        population_label = table_population_dt$population_label[pop_i],
        by_var = table_by_dt$by_var[by_i],
        by_slug = table_by_dt$by_slug[by_i]
      )
    ][
      !(population_slug == "arise_eligible" & by_var == "arise_eligible")
    ][]
  ),

  tar_target(
    table_spec_data_list,
    table_population_data_list[[table_spec_dt$pop_i]],
    pattern = map(table_spec_dt),
    iteration = "list"
  ),

  # ---- variable sets --------------------------------------------------------
  tar_target(
    table_demographics_vars,
    c(
      "age_years",
      "gender",
      "priority.ethnicity.desc.L1",
      "nzdep2023_int",
      "m3_score",
      "arise_eligible"
    )
  ),

  tar_target(
    table_severity_vars,
    c(
      "triage_category",
      "news",
      "first_lactate",
      "first_sbp",
      "lowest_sbp",
      "first_heart_rate",
      "first_resp_rate",
      "first_temperature"
    )
  ),

  tar_target(
    table_infection_vars,
    c("primary_infection_site", "primary_growth_species")
  ),

  tar_target(
    table_treatment_vars,
    c(
      "time_to_first_abx",
      "first_antibiotic_grp",
      "first_antibiotics_appropriate",
      "iv_fluids_vol_before",
      "iv_fluids_vol_ed",
      "primary_vasopressor_bolus",
      "primary_vasopressor_infusion"
    )
  ),

  tar_target(
    table_outcome_vars,
    c(
      "ed_disposition",
      "mort_in_hospital",
      "mort.30.day",
      "mort.90.day",
      "daoh"
    )
  ),

  # Reported as median [IQR] rather than mean (SD)
  tar_target(
    table_skewed_vars,
    c(
      "news",
      "nzdep2023_int",
      "first_lactate",
      "m3_score",
      "daoh",
      "time_to_first_abx",
      "iv_fluids_vol_before",
      "iv_fluids_vol_ed"
    )
  ),

  # ---- tables ---------------------------------------------------------------
  tar_target(
    table_demographics_gt_list,
    list(
      table_family = "demographics",
      population_slug = table_spec_dt$population_slug,
      population_label = table_spec_dt$population_label,
      by_var = table_spec_dt$by_var,
      by_slug = table_spec_dt$by_slug,
      table = build_summary_table(
        dt = table_spec_data_list,
        vars = setdiff(table_demographics_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list,
        skewed_vars = table_skewed_vars,
        continuous_vars = "nzdep2023_int",
        digits = list(age_years ~ 1, nzdep2023_int ~ 0, m3_score ~ 2),
        simulate_fisher = TRUE
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    table_severity_gt_list,
    list(
      table_family = "severity",
      population_slug = table_spec_dt$population_slug,
      population_label = table_spec_dt$population_label,
      by_var = table_spec_dt$by_var,
      by_slug = table_spec_dt$by_slug,
      table = build_summary_table(
        dt = table_spec_data_list,
        vars = setdiff(table_severity_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list,
        skewed_vars = table_skewed_vars,
        digits = list(first_lactate ~ 1, first_sbp ~ 0, first_temperature ~ 1),
        simulate_fisher = TRUE
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    table_infection_gt_list,
    list(
      table_family = "infection",
      population_slug = table_spec_dt$population_slug,
      population_label = table_spec_dt$population_label,
      by_var = table_spec_dt$by_var,
      by_slug = table_spec_dt$by_slug,
      table = build_summary_table(
        dt = table_spec_data_list,
        vars = setdiff(table_infection_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list,
        skewed_vars = table_skewed_vars,
        simulate_fisher = TRUE
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    table_treatment_gt_list,
    list(
      table_family = "treatments",
      population_slug = table_spec_dt$population_slug,
      population_label = table_spec_dt$population_label,
      by_var = table_spec_dt$by_var,
      by_slug = table_spec_dt$by_slug,
      table = build_summary_table(
        dt = table_spec_data_list,
        vars = setdiff(table_treatment_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list,
        skewed_vars = table_skewed_vars,
        digits = list(
          time_to_first_abx ~ 0,
          iv_fluids_vol_before ~ 0,
          iv_fluids_vol_ed ~ 0
        ),
        simulate_fisher = TRUE
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    table_outcome_gt_list,
    list(
      table_family = "outcomes",
      population_slug = table_spec_dt$population_slug,
      population_label = table_spec_dt$population_label,
      by_var = table_spec_dt$by_var,
      by_slug = table_spec_dt$by_slug,
      table = build_summary_table(
        dt = table_spec_data_list,
        vars = setdiff(table_outcome_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list,
        skewed_vars = table_skewed_vars,
        digits = list(daoh ~ 0),
        simulate_fisher = TRUE
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  # ---- output ---------------------------------------------------------------

  tar_target(
    table_demographics_docx_file_list,
    write_summary_table_list(
      table_demographics_gt_list,
      table_output_directory_path,
      label_list,
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(table_demographics_gt_list),
    format = "file"
  ),

  tar_target(
    table_severity_docx_file_list,
    write_summary_table_list(
      table_severity_gt_list,
      table_output_directory_path,
      label_list,
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(table_severity_gt_list),
    format = "file"
  ),

  tar_target(
    table_infection_docx_file_list,
    write_summary_table_list(
      table_infection_gt_list,
      table_output_directory_path,
      label_list,
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(table_infection_gt_list),
    format = "file"
  ),

  tar_target(
    table_treatment_docx_file_list,
    write_summary_table_list(
      table_treatment_gt_list,
      table_output_directory_path,
      label_list,
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(table_treatment_gt_list),
    format = "file"
  ),

  tar_target(
    table_outcome_docx_file_list,
    write_summary_table_list(
      table_outcome_gt_list,
      table_output_directory_path,
      label_list,
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(table_outcome_gt_list),
    format = "file"
  ),

  # ---- DAOH bootstrap, branched over the same specs ------------------------
  tar_target(
    daoh_boot_spec_dt,
    table_spec_dt
  ),
  tar_target(
    daoh_boot_dt_list,
    groupingsets(
      table_spec_data_list[!is.na(daoh)],
      j = boot_daoh(daoh, R = boot_R, conf = boot_conf),
      by = daoh_boot_spec_dt$by_var,
      sets = list(character(0), daoh_boot_spec_dt$by_var)
    ),
    pattern = map(daoh_boot_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    daoh_boot_ft_list,
    list(
      table_family = "daoh_bootstrap",
      population_slug = daoh_boot_spec_dt$population_slug,
      population_label = daoh_boot_spec_dt$population_label,
      by_var = daoh_boot_spec_dt$by_var,
      by_slug = daoh_boot_spec_dt$by_slug,
      table = draw_daoh_boot_table(
        boot_dt = daoh_boot_dt_list,
        stratum_var = daoh_boot_spec_dt$by_var,
        by_vars = daoh_boot_spec_dt$by_var,
        labels = label_list
      )$flextable
    ),
    pattern = map(daoh_boot_spec_dt, daoh_boot_dt_list),
    iteration = "list"
  ),

  tar_target(
    daoh_boot_docx_file_list,
    write_summary_table_list(
      daoh_boot_ft_list,
      table_output_directory_path,
      label_list,
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(daoh_boot_ft_list),
    format = "file"
  ),

  # ---- label lists ---------------------------------------------------------
  tar_target(
    covariate_set_label_list,
    list(
      m0 = "Unadjusted",
      m1 = "+ age, gender",
      m2 = "+ deprivation, comorbidity",
      m3_news = "+ NEWS",
      m3_comp = "+ vital sign components",
      m4 = "+ NEWS, lactate",
      m5 = "+ NEWS, triage category"
    )
  ),

  tar_target(
    population_label_list,
    list(all_sepsis = "All severe sepsis", arise_eligible = "ARISE eligible")
  ),

  # ---- specification -------------------------------------------------------
  tar_target(regression_tau_primary, c(0.1, 0.25, 0.5, 0.75, 0.9)),
  tar_target(regression_tau_grid, seq(0.05, 0.95, by = 0.05)),
  tar_target(regression_boot_R, 1000L),
  tar_target(regression_m3_form, "spline"),

  tar_target(
    regression_exposure_dt,
    data.table(
      exposure = c("arise_eligible", "priority.ethnicity.desc.L1"),
      exposure_slug = c("arise_eligibility", "ethnicity"),
      reference = c("level", "population"),
      facet = c("~ covariate_set", "population_slug ~ covariate_set")
    )
  ),

  tar_target(
    regression_spec_dt,
    build_regression_spec_dt(
      exposures = regression_exposure_dt$exposure,
      taus_primary = regression_tau_primary,
      taus_grid = regression_tau_grid,
      populations = table_population_dt$population_slug,
      arise_max_rung = c("m0", "m1", "m2", "m3_news", "m4")
    )[m3_form %chin% c("none", regression_m3_form)]
  ),

  tar_target(
    regression_spec_data_list,
    table_population_data_list[[
      match(
        regression_spec_dt$population_slug,
        table_population_dt$population_slug
      )
    ]],
    pattern = map(regression_spec_dt),
    iteration = "list"
  ),

  tar_target(
    regression_group_dt,
    data.table(
      group_slug = c("main", "severity", "triage"),
      rungs = I(list(
        c("m0", "m1", "m2", "m3_news", "m3_comp", "m4"),
        c("m3_news", "m3_comp"),
        c("m3_news", "m5")
      )),
      caption_stem = c(
        "Difference in DAOH90 across the covariate ladder",
        "Difference in DAOH90 under aggregate versus decomposed severity adjustment",
        "Difference in DAOH90 with and without adjustment for triage category"
      ),
      footnote = c(
        paste(
          "The vital sign components model substitutes the individual vital",
          "signs for the NEWS summary rather than adding to it, and is shown",
          "for comparison rather than as a further step in the sequence."
        ),
        paste(
          "The two models differ only in how presenting severity is",
          "represented."
        ),
        paste(
          "Triage category plausibly lies on the causal pathway from",
          "ethnicity to outcome, so the triage-adjusted estimate is a",
          "direct effect and is not comparable with the total effects",
          "reported in the main analysis."
        )
      )
    )
  ),

  # ---- fits and effects ----------------------------------------------------
  tar_target(
    regression_fit_list,
    fit_regression_model(
      spec = regression_spec_dt,
      dt = regression_spec_data_list
    ),
    pattern = map(regression_spec_dt, regression_spec_data_list),
    iteration = "list"
  ),

  tar_target(vcov_boot_R, 500L),
  tar_target(regression_boot_method, "rsample"),

  tar_target(
    regression_vcov_list,
    build_regression_vcov(regression_fit_list, R = vcov_boot_R),
    pattern = map(regression_fit_list),
    iteration = "list"
  ),

  tar_target(
    regression_effect_dt,
    rbindlist(
      lapply(regression_exposure_dt[, .I], \(i) {
        extract_regression_effects(
          model_list = regression_fit_list,
          vcov_list = regression_vcov_list,
          exposure = regression_exposure_dt$exposure[i],
          reference = regression_exposure_dt$reference[i],
          boot_method = regression_boot_method,
          boot_R = regression_boot_R
        )
      }),
      fill = TRUE
    ),
    pattern = map(regression_fit_list, regression_vcov_list)
  ),

  tar_target(
    regression_primary_effect_dt,
    regression_effect_dt[tau_role == "primary"]
  ),

  tar_target(
    regression_inventory_dt,
    rbindlist(
      lapply(regression_fit_list, \(m) {
        as.data.table(m[c(
          "spec_id",
          "population_slug",
          "covariate_set",
          "m3_form",
          "model_type",
          "tau",
          "tau_role",
          "n",
          "n_dropped",
          "n_params",
          "epp",
          "thin",
          "nonunique_solution",
          "nonpositive_fis",
          "estimable",
          "reason"
        )])
      }),
      fill = TRUE
    )
  ),

  # ---- scales and labellers ------------------------------------------------
  tar_target(
    regression_tau_scale,
    regression_tau_x_scale(breaks = regression_tau_primary)
  ),
  tar_target(
    regression_floor_fills,
    c(floor = "grey88", transition = "grey95")
  ),
  tar_target(regression_effect_scale, regression_effect_y_scale()),

  tar_target(plot_continuous_caption, summary_plot_continuous_caption()),
  tar_target(plot_categorical_caption, summary_plot_categorical_caption()),
  tar_target(plot_discrete_caption, summary_plot_discrete_caption()),
  tar_target(
    plot_daoh_caption,
    summary_plot_daoh_caption(
      y_trans_note = if (daoh_plot_y_trans == "none") {
        NULL
      } else {
        paste(daoh_plot_y_trans, "transformed")
      }
    )
  ),
  tar_target(
    plot_discrete_y_scale,
    summary_plot_count_scale(
      trans = "none",
      name = "Percentage within group",
      labels = scales::percent_format(accuracy = 1)
    )
  ),

  tar_target(power_n_scale, power_plot_n_scale()),
  tar_target(power_power_scale, power_plot_power_scale()),
  tar_target(power_delta_scale, power_plot_delta_scale(aes = 'colour')),
  tar_target(power_delta_fill_scale, power_plot_delta_scale(aes = 'fill')),

  tar_target(
    regression_colour_scale_list,
    regression_contrast_colour_scale(
      regression_exposure_dt$exposure,
      label_list
    ),
    pattern = map(regression_exposure_dt),
    iteration = "list"
  ),

  tar_target(
    regression_shape_scale,
    ggplot2::scale_shape_manual(
      values = c("FALSE" = 16, "TRUE" = 21),
      labels = c("FALSE" = "Unique", "TRUE" = "Non-unique"),
      name = "Quantile regression solution",
      na.translate = FALSE
    )
  ),

  tar_target(
    regression_facet_labeller,
    summary_plot_facet_labeller(
      covariate_set = covariate_set_label_list,
      population_slug = population_label_list
    )
  ),

  tar_target(
    regression_facet,
    function(scales = "free_y") {
      ggplot2::facet_wrap(
        ~covariate_set,
        ncol = 1,
        scales = scales,
        labeller = summary_plot_facet_labeller(
          covariate_set = covariate_set_label_list
        )
      )
    }
  ),

  # ---- plots ---------------------------------------------------------------

  tar_target(
    regression_single_plot_spec_dt,
    {
      combos <- unique(regression_spec_dt[, .(population_slug, covariate_set)])
      grid <- combos[,
        CJ(exposure_i = regression_exposure_dt[, .I], k = .I, sorted = FALSE),
        by = .(population_slug, covariate_set)
      ]
      grid[, `:=`(
        exposure = regression_exposure_dt$exposure[exposure_i],
        exposure_slug = regression_exposure_dt$exposure_slug[exposure_i]
      )]
      unique(grid[
        !(exposure == "arise_eligible" &
          population_slug == "arise_eligible"),
        .(population_slug, covariate_set, exposure, exposure_slug)
      ])
    }
  ),

  tar_target(
    regression_single_plot_list,
    c(
      list(
        plot_family = paste0(
          "effect_by_tau_",
          regression_single_plot_spec_dt$exposure_slug,
          "_",
          regression_single_plot_spec_dt$covariate_set
        ),
        population_slug = file.path(
          "regression",
          regression_single_plot_spec_dt$population_slug
        ),
        by_var = regression_single_plot_spec_dt$exposure,
        by_slug = regression_single_plot_spec_dt$exposure_slug
      ),
      build_regression_tau_plot(
        effect_dt = regression_effect_dt,
        exposure_var = regression_single_plot_spec_dt$exposure,
        covariate_sets = regression_single_plot_spec_dt$covariate_set,
        populations = regression_single_plot_spec_dt$population_slug,
        panel_height_in = 3.0,
        floor_fill = regression_floor_fills[["floor"]],
        transition_fill = regression_floor_fills[["transition"]]
      )
    ),
    pattern = map(regression_single_plot_spec_dt),
    iteration = "list"
  ),

  tar_target(
    regression_group_plot_spec_dt,
    {
      # Which rungs exist in which population, taken from the spec table rather
      # than restated, so the m0-to-m2 restriction propagates automatically
      avail <- unique(regression_spec_dt[, .(population_slug, covariate_set)])

      grid <- CJ(
        group_i = regression_group_dt[, .I],
        exposure_i = regression_exposure_dt[, .I],
        population_slug = table_population_dt$population_slug,
        sorted = FALSE
      )

      grid[, `:=`(
        group_slug = regression_group_dt$group_slug[group_i],
        exposure = regression_exposure_dt$exposure[exposure_i],
        exposure_slug = regression_exposure_dt$exposure_slug[exposure_i]
      )]
      grid[, rungs := regression_group_dt$rungs[group_i]]

      # Keep only groups whose rungs are all fitted in that population
      grid[,
        complete := mapply(
          \(r, p) all(r %chin% avail[population_slug == p, covariate_set]),
          rungs,
          population_slug
        )
      ]

      grid[
        complete == TRUE &
          !(exposure == "arise_eligible" &
            population_slug == "arise_eligible"),
        .(group_slug, exposure, exposure_slug, population_slug, rungs)
      ]
    }
  ),

  tar_target(
    regression_group_plot_list,
    c(
      list(
        plot_family = paste0(
          "effect_by_tau_",
          regression_group_plot_spec_dt$exposure_slug,
          "_",
          regression_group_plot_spec_dt$group_slug
        ),
        population_slug = file.path(
          "regression",
          regression_group_plot_spec_dt$population_slug
        ),
        by_var = regression_group_plot_spec_dt$exposure,
        by_slug = regression_group_plot_spec_dt$exposure_slug
      ),
      build_regression_tau_plot(
        effect_dt = regression_effect_dt,
        exposure_var = regression_group_plot_spec_dt$exposure,
        covariate_sets = unlist(regression_group_plot_spec_dt$rungs),
        populations = regression_group_plot_spec_dt$population_slug,
        max_height_in = Inf,
        floor_fill = regression_floor_fills[["floor"]],
        transition_fill = regression_floor_fills[["transition"]]
      )
    ),
    pattern = map(regression_group_plot_spec_dt),
    iteration = "list"
  ),

  # ---- tables --------------------------------------------------------------
  tar_target(
    regression_table_spec_dt,
    {
      avail <- unique(regression_spec_dt[, .(population_slug, covariate_set)])

      grid <- CJ(
        group_i = regression_group_dt[, .I],
        exposure_i = regression_exposure_dt[, .I],
        population_slug = table_population_dt$population_slug,
        sorted = FALSE
      )

      grid[, `:=`(
        group_slug = regression_group_dt$group_slug[group_i],
        caption_stem = regression_group_dt$caption_stem[group_i],
        footnote = regression_group_dt$footnote[group_i],
        exposure = regression_exposure_dt$exposure[exposure_i],
        exposure_slug = regression_exposure_dt$exposure_slug[exposure_i]
      )]
      grid[, rungs := regression_group_dt$rungs[group_i]]

      # Keep only groups whose rungs are all fitted in that population
      grid[,
        complete := mapply(
          \(r, p) all(r %chin% avail[population_slug == p, covariate_set]),
          rungs,
          population_slug
        )
      ]

      grid[
        complete == TRUE &
          !(exposure == "arise_eligible" &
            population_slug == "arise_eligible"),
        .(
          group_slug,
          caption_stem,
          footnote,
          exposure,
          exposure_slug,
          population_slug,
          rungs
        )
      ]
    }
  ),

  tar_target(
    regression_ladder_table_list,
    c(
      list(
        table_family = paste0(
          "ladder_",
          regression_table_spec_dt$group_slug,
          "_",
          regression_table_spec_dt$exposure_slug
        ),
        population_slug = regression_table_spec_dt$population_slug,
        caption_stem = regression_table_spec_dt$caption_stem,
        by_var = regression_table_spec_dt$exposure,
        by_slug = regression_table_spec_dt$exposure_slug
      ),
      build_regression_ladder_table(
        effect_dt = regression_primary_effect_dt,
        exposure_var = regression_table_spec_dt$exposure,
        population = regression_table_spec_dt$population_slug,
        covariate_sets = unlist(regression_table_spec_dt$rungs),
        covariate_set_labels = covariate_set_label_list,
        footnote = regression_table_spec_dt$footnote
      )
    ),
    pattern = map(regression_table_spec_dt),
    iteration = "list"
  ),
  tar_target(
    regression_ladder_table_docx_file_list,
    write_table(
      table = regression_ladder_table_list$flextable,
      filename = paste0(regression_ladder_table_list$table_family, ".docx"),
      path = file.path(
        table_output_directory_path,
        regression_ladder_table_list$population_slug
      ),
      caption = paste0(
        "Difference in DAOH90 by ",
        lower_first(label_list[[regression_ladder_table_list$by_var]]),
        ": ",
        population_label_list[[
          regression_ladder_table_list$population_slug
        ]]
      ),
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(regression_ladder_table_list),
    format = "file"
  ),

  tar_target(
    regression_ame_table_list,
    c(
      list(
        table_family = paste0(
          "marginal_effects_",
          regression_coef_spec_dt$slug
        ),
        population_slug = regression_coef_spec_dt$population_slug,
        population_label = regression_coef_spec_dt$population_label,
        estimator_label = regression_coef_spec_dt$estimator_label
      ),
      build_regression_ame_table(
        ame_dt = regression_ame_dt,
        population_slug = regression_coef_spec_dt$population_slug,
        model_type = regression_coef_spec_dt$model_type,
        tau = regression_coef_spec_dt$tau,
        covariate_sets = regression_coef_rungs_list,
        covariate_set_labels = covariate_set_label_list
      )
    ),
    pattern = map(regression_coef_spec_dt, regression_coef_rungs_list),
    iteration = "list"
  ),

  tar_target(
    regression_ame_table_docx_file_list,
    write_table(
      table = regression_ame_table_list$flextable,
      filename = paste0(regression_ame_table_list$table_family, ".docx"),
      path = file.path(
        table_output_directory_path,
        regression_ame_table_list$population_slug
      ),
      caption = paste0(
        "Average marginal effects across the covariate ladder: ",
        regression_ame_table_list$population_label,
        ", ",
        regression_ame_table_list$estimator_label
      ),
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(regression_ame_table_list),
    format = "file"
  ),

  tar_target(
    regression_inventory_table,
    build_regression_inventory_table(
      regression_inventory_dt,
      covariate_set_labels = covariate_set_label_list,
      population_labels = population_label_list
    )
  ),

  tar_target(
    regression_inventory_docx_file,
    write_table(
      table = regression_inventory_table$flextable,
      filename = "regression_model_inventory.docx",
      path = file.path(table_output_directory_path, "diagnostics"),
      caption = "Regression model inventory and fit diagnostics",
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    format = "file"
  ),

  tar_target(
    regression_single_plot_pdf_file_list,
    write_summary_plot_list(
      plot_list = regression_single_plot_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = c(
        list(
          regression_tau_scale,
          regression_facet(scales = "fixed"),
          regression_tau_caption(p_zero = regression_single_plot_list$p_zero)
        ),
        if (
          regression_single_plot_list$by_var == "priority.ethnicity.desc.L1"
        ) {
          c(
            regression_ethnicity_contrast_scale(
              name = label_list[["priority.ethnicity.desc.L1"]]
            ),
            list(regression_effect_y_scale(
              "Difference in DAOH90 from population average (days)"
            ))
          )
        } else {
          c(
            regression_arise_contrast_scale(),
            list(regression_effect_y_scale(
              "Difference in DAOH90, eligible vs not (days)"
            ))
          )
        }
      ),
      device_ext = plot_device_ext
    ),
    pattern = map(regression_single_plot_list),
    format = "file"
  ),

  tar_target(
    regression_group_plot_pdf_file_list,
    write_summary_plot_list(
      plot_list = regression_group_plot_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = c(
        list(
          regression_tau_scale,
          regression_facet(scales = "fixed"),
          regression_tau_caption(p_zero = regression_group_plot_list$p_zero)
        ),
        if (regression_group_plot_list$by_var == "priority.ethnicity.desc.L1") {
          c(
            regression_ethnicity_contrast_scale(
              name = label_list[["priority.ethnicity.desc.L1"]]
            ),
            list(regression_effect_y_scale(
              "Difference in DAOH90 from population average (days)"
            ))
          )
        } else {
          c(
            regression_arise_contrast_scale(),
            list(regression_effect_y_scale(
              "Difference in DAOH90, eligible vs not (days)"
            ))
          )
        }
      ),
      device_ext = plot_device_ext
    ),
    pattern = map(regression_group_plot_list),
    format = "file"
  ),

  # ==========================================================================
  # Model coefficient tables
  #
  # One table per population and estimator, columns being the rungs of the
  # covariate ladder. Complements the marginal-effects tables rather than
  # replacing them: this shows the model, those show the estimand.
  #
  # Both exposures appear as rows in the same table. A coefficient table shows
  # every term, so splitting by exposure would mean hiding coefficients; the
  # split exists in the marginal-effects tables only because the estimand
  # differs between the two exposures there.
  # ==========================================================================

  tar_target(
    regression_term_group_vec,
    regression_term_groups(exposures = regression_exposure_dt$exposure)
  ),

  tar_target(
    regression_coef_spec_dt,
    {
      est <- rbind(
        data.table(model_type = "lm", tau = NA_real_),
        data.table(model_type = "rq", tau = regression_tau_primary)
      )

      spec <- CJ(
        pop_i = table_population_dt[, .I],
        est_i = est[, .I],
        sorted = FALSE
      )
      spec[, `:=`(
        population_slug = table_population_dt$population_slug[pop_i],
        population_label = table_population_dt$population_label[pop_i],
        model_type = est$model_type[est_i],
        tau = est$tau[est_i]
      )]

      spec[,
        slug := paste0(
          model_type,
          fifelse(is.na(tau), "", sprintf("_tau%03d", round(tau * 100)))
        )
      ]

      spec[,
        estimator_label := fifelse(
          model_type == "lm",
          "linear regression",
          paste0("quantile regression at \u03c4 = ", format(tau, nsmall = 2))
        )
      ]

      spec[, .(
        population_slug,
        population_label,
        model_type,
        tau,
        slug,
        estimator_label
      )]
    }
  ),

  # Rungs available in each population, taken from the fit spec rather than
  # restated, so the m0-to-m2 restriction on the ARISE-eligible cohort
  # propagates without a second place to keep in step.
  tar_target(
    regression_coef_rungs_list,
    {
      main <- unlist(regression_group_dt[group_slug == "main", rungs])
      avail <- unique(regression_spec_dt[
        population_slug == regression_coef_spec_dt$population_slug,
        covariate_set
      ])
      intersect(main, avail)
    },
    pattern = map(regression_coef_spec_dt),
    iteration = "list"
  ),

  tar_target(
    regression_coef_table_list,
    c(
      list(
        table_family = paste0("coefficients_", regression_coef_spec_dt$slug),
        population_slug = regression_coef_spec_dt$population_slug,
        population_label = regression_coef_spec_dt$population_label,
        model_type = regression_coef_spec_dt$model_type,
        tau = regression_coef_spec_dt$tau,
        estimator_label = regression_coef_spec_dt$estimator_label
      ),
      build_regression_coef_table(
        fit_list = regression_fit_list,
        vcov_list = regression_vcov_list,
        population_slug = regression_coef_spec_dt$population_slug,
        model_type = regression_coef_spec_dt$model_type,
        tau = regression_coef_spec_dt$tau,
        covariate_sets = regression_coef_rungs_list,
        covariate_set_labels = covariate_set_label_list,
        labels = label_list
      )
    ),
    pattern = map(regression_coef_spec_dt, regression_coef_rungs_list),
    iteration = "list"
  ),

  tar_target(
    regression_coef_table_docx_file_list,
    write_table(
      table = regression_coef_table_list$flextable,
      filename = paste0(regression_coef_table_list$table_family, ".docx"),
      path = file.path(
        table_output_directory_path,
        regression_coef_table_list$population_slug
      ),
      caption = paste0(
        "Model coefficients across the covariate ladder: ",
        regression_coef_table_list$population_label,
        ", ",
        regression_coef_table_list$estimator_label
      ),
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(regression_coef_table_list),
    format = "file"
  ),

  tar_target(
    regression_ame_dt,
    build_regression_ame_dt(
      model_list = regression_fit_list,
      vcov_list = regression_vcov_list,
      labels = label_list
    ),
    pattern = map(regression_fit_list, regression_vcov_list)
  ),

  tar_target(
    regression_ame_forest_plot_list,
    c(
      list(
        plot_family = "forest_effects",
        population_slug = file.path(
          "regression",
          table_population_dt$population_slug
        ),
        by_slug = "ladder"
      ),
      build_regression_forest_plot(
        estimate_dt = regression_ame_dt,
        population = table_population_dt$population_slug,
        covariate_sets = unlist(
          regression_group_dt[group_slug == "main", rungs]
        ),
        term_groups = regression_term_group_vec,
        covariate_set_labels = covariate_set_label_list,
        exposure_terms = regression_exposure_dt$exposure,
        taus = regression_tau_primary,
        title = paste0(
          "Average marginal effects across the covariate ladder: ",
          table_population_dt$population_label
        )
      )
    ),
    pattern = map(table_population_dt),
    iteration = "list"
  ),

  tar_target(
    regression_ame_forest_pdf_file_list,
    write_summary_plot_list(
      plot_list = regression_ame_forest_plot_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = list(
        ggplot2::scale_x_continuous(name = "Effect (days of DAOH\u2089\u2080)"),
        ggplot2::scale_y_discrete(name = NULL),
        ggplot2::scale_colour_brewer(palette = "Dark2", name = "Model"),
        # regression_shape_scale,
        ggplot2::labs(
          caption = paste(
            "Average marginal effects with 95% delta-method intervals from a",
            "bootstrapped covariance matrix, standardised over the observed",
            "covariate distribution. Continuous covariates are average slopes",
            "per unit; the comorbidity spline is collapsed to a single average",
            "slope. Ethnicity is expressed relative to the population average.",
            "Panels are not commensurable: the first is an effect on the mean,",
            "the others on the stated percentile."
          )
        )
      ),
      device_ext = plot_device_ext
    ),
    pattern = map(regression_ame_forest_plot_list),
    format = "file"
  ),

  tar_target(
    regression_coef_dt,
    build_regression_coef_dt(
      model_list = regression_fit_list,
      vcov_list = regression_vcov_list,
      labels = label_list
    ),
    pattern = map(regression_fit_list, regression_vcov_list)
  ),

  tar_target(
    regression_coef_forest_plot_list,
    c(
      list(
        plot_family = "forest_coefficients",
        population_slug = file.path(
          "regression",
          table_population_dt$population_slug
        ),
        by_slug = "ladder"
      ),
      build_regression_forest_plot(
        estimate_dt = regression_coef_dt,
        population = table_population_dt$population_slug,
        covariate_sets = unlist(
          regression_group_dt[group_slug == "main", rungs]
        ),
        term_groups = regression_term_group_vec,
        covariate_set_labels = covariate_set_label_list,
        exposure_terms = regression_exposure_dt$exposure,
        taus = regression_tau_primary,
        title = paste0(
          "Model coefficients: ",
          table_population_dt$population_label
        )
      )
    ),
    pattern = map(table_population_dt),
    iteration = "list"
  ),

  tar_target(
    regression_coef_forest_plot_pdf_file_list,
    write_summary_plot_list(
      plot_list = regression_coef_forest_plot_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = list(
        ggplot2::scale_x_continuous(
          name = "Coefficient (days of DAOH\u2089\u2080)"
        ),
        ggplot2::scale_y_discrete(name = NULL),
        ggplot2::scale_colour_brewer(palette = "Dark2", name = "Model"),
        # regression_shape_scale,
        ggplot2::labs(
          caption = paste(
            "Points are model coefficients with 95% confidence intervals from a",
            "bootstrapped covariance matrix, using a normal approximation on the",
            "coefficient scale. Panels are not commensurable: the first is a",
            "difference in mean DAOH90, the others differences in the stated",
            "percentile. Ethnicity coefficients are relative to the reference",
            "level, not to the population average as in the marginal effects",
            "tables."
          )
        )
      ),
      device_ext = plot_device_ext
    ),
    pattern = map(regression_coef_forest_plot_list),
    format = "file"
  ),

  # ==========================================================================
  # Summary plots
  #
  # Branched over the same population x stratification grid as the tables
  # (table_spec_dt / table_spec_data_list). Continuous and categorical
  # variables are separate families: boxplots and proportion bars cannot
  # share a panel grid.
  #
  # Output: <output>/plots/<population_slug>/<family>_by_<by_slug>.pdf
  # 6 inches wide for A4; height returned by the build function, capped at 9.5.
  # ==========================================================================

  # ---- output settings ------------------------------------------------------
  tar_target(plot_width_in, 6),
  tar_target(plot_device_ext, "pdf"),
  tar_target(plot_palette, "Set2"),

  tar_target(
    plot_output_directory_path,
    file.path(output_directory_path, "plots")
  ),

  # ---- reusable themes and scales ------------------------------------------
  # Continuous plots need x-label rotation when there are many groups, so the
  # theme is branched. Categorical plots have a continuous x axis, so one
  # unbranched theme serves all of them.
  tar_target(
    plot_group_n_list,
    uniqueN(na.omit(table_spec_data_list[[table_spec_dt$by_var]])),
    pattern = map(table_spec_dt, table_spec_data_list)
  ),

  tar_target(
    plot_theme_continuous_list,
    summary_plot_theme(n_groups = plot_group_n_list, legend = FALSE),
    pattern = map(plot_group_n_list),
    iteration = "list"
  ),

  tar_target(
    plot_theme_categorical,
    summary_plot_theme(legend = TRUE)
  ),

  tar_target(
    plot_fill_scale_list,
    summary_plot_fill_scale(table_spec_dt$by_var, label_list, plot_palette),
    pattern = map(table_spec_dt),
    iteration = "list"
  ),

  tar_target(plot_percent_scale, summary_plot_percent_scale()),

  tar_target(
    plot_scales_categorical_list,
    list(plot_percent_scale, plot_fill_scale_list),
    pattern = map(plot_fill_scale_list),
    iteration = "list"
  ),

  # ==========================================================================
  # Power analysis for the proposed ARISE FLUIDS sub-study
  #
  # Branched over population. ARISE FLUIDS will recruit from patients meeting
  # its eligibility criteria, so the ARISE-eligible cohort supplies the
  # conceptually correct parameters; the full severe sepsis cohort is retained
  # because it estimates the same quantities from roughly twice the sample and
  # shows how far the conclusion depends on which population is used.
  #
  # Both the standard deviation and the Māori proportion are estimated, so both
  # are carried with intervals rather than as point values.
  # ==========================================================================

  tar_target(power_n_total, c(1, seq(100, 2000, by = 25))),
  tar_target(power_delta, c(5, 7, 10, 15)),
  tar_target(power_boot_R, 2000L),
  tar_target(power_protocol_p, 0.20),
  tar_target(power_control_ratio, 1),
  tar_target(arise_planned_n, 300),

  tar_target(
    power_estimand_dt,
    data.table(
      estimand = c("difference", "interaction"),
      estimand_slug = c("difference", "interaction"),
      estimand_label = c(
        "Difference in mean DAOH90 between M\u0101ori and non-M\u0101ori",
        "Reduction in the M\u0101ori/non-M\u0101ori gap among trial participants"
      )
    )
  ),

  tar_target(
    power_spec_dt,
    CJ(
      pop_i = table_population_dt[, .I],
      est_i = power_estimand_dt[, .I],
      sorted = FALSE
    )[,
      `:=`(
        population_slug = table_population_dt$population_slug[pop_i],
        population_label = table_population_dt$population_label[pop_i],
        estimand = power_estimand_dt$estimand[est_i],
        estimand_slug = power_estimand_dt$estimand_slug[est_i],
        estimand_label = power_estimand_dt$estimand_label[est_i]
      )
    ][]
  ),

  tar_target(
    power_spec_data_list,
    table_population_data_list[[power_spec_dt$pop_i]],
    pattern = map(power_spec_dt),
    iteration = "list"
  ),

  tar_target(
    power_dt_list,
    c(
      as.list(power_spec_dt[, .(
        population_slug,
        population_label,
        estimand,
        estimand_slug,
        estimand_label
      )]),
      list(
        dt = build_power_boot_dt(
          dt = power_spec_data_list,
          n_total = power_n_total,
          delta = power_delta,
          estimand = power_spec_dt$estimand,
          control_ratio = power_control_ratio,
          R = power_boot_R
        )
      )
    ),
    pattern = map(power_spec_dt, power_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    power_protocol_dt_list,
    build_power_boot_dt(
      dt = power_spec_data_list,
      n_total = power_n_total,
      delta = power_delta,
      estimand = power_spec_dt$estimand,
      control_ratio = power_control_ratio,
      R = power_boot_R,
      p_fixed = power_protocol_p
    ),
    pattern = map(power_spec_dt, power_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    power_table_list,
    c(
      list(
        table_family = paste0("power_", power_dt_list$estimand_slug),
        population_slug = power_dt_list$population_slug,
        population_label = power_dt_list$population_label,
        estimand_slug = power_dt_list$estimand_slug,
        estimand_label = power_dt_list$estimand_label
      ),
      build_power_table(power_dt_list$dt)
    ),
    pattern = map(power_dt_list),
    iteration = "list"
  ),

  tar_target(
    power_plot_list,
    c(
      list(
        plot_family = "power",
        population_slug = file.path("power", power_dt_list$population_slug),
        by_slug = power_dt_list$estimand_slug,
        estimand_label = power_dt_list$estimand_label
      ),
      build_power_plot(
        power_dt = power_dt_list$dt,
        protocol_dt = power_protocol_dt_list$dt,
        n_marks = arise_planned_n,
        title = paste0(
          power_dt_list$estimand_label,
          ": ",
          power_dt_list$population_label
        )
      )
    ),
    pattern = map(power_dt_list, power_protocol_dt_list),
    iteration = "list"
  ),

  # ---- output --------------------------------------------------------------
  tar_target(
    power_output_directory_path,
    file.path(output_directory_path, "power")
  ),

  tar_target(
    power_table_docx_file_list,
    write_table(
      table = power_table_list$flextable,
      filename = paste0("power_", power_table_list$estimand_slug, ".docx"),
      path = file.path(
        power_output_directory_path,
        power_table_list$population_slug
      ),
      caption = paste0(
        "Power to detect a difference in mean DAOH90 between M\u0101ori and ",
        "non-M\u0101ori: ",
        power_table_list$population_label
      ),
      width_in = table_docx_width_in,
      font_size = table_docx_font_size,
      pr_section = landscape_ft_prop_section
    ),
    pattern = map(power_table_list),
    format = "file"
  ),

  tar_target(
    power_caption_list,
    power_plot_caption(
      n_planned = arise_planned_n,
      p_observed = power_dt_list$dt$p_group[1],
      protocol = power_plot_list$has_protocol,
      envelope = power_plot_list$has_interval
    ),
    pattern = map(power_dt_list, power_plot_list),
    iteration = "list"
  ),

  tar_target(
    power_plot_pdf_file_list,
    write_summary_plot_list(
      plot_list = power_plot_list,
      path = output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = list(
        power_n_scale,
        power_power_scale,
        power_caption_list,
        power_delta_scale,
        power_delta_fill_scale
      ),
      device_ext = plot_device_ext
    ),
    pattern = map(power_plot_list, power_caption_list),
    format = "file"
  ),

  tar_target(
    power_readme_file_list,
    write_output_readme(
      path = file.path(
        power_output_directory_path,
        power_table_list$population_slug
      ),
      title = paste("Power analysis:", power_table_list$population_label),
      description = paste(
        "Power to detect a difference in mean DAOH90 between M\u0101ori and",
        "non-M\u0101ori at a range of trial sizes. These figures inform the",
        "design of the proposed ARISE FLUIDS sub-study; they do not power the",
        "present analysis, which is descriptive."
      ),
      files = c(power_table_docx_file_list, power_plot_pdf_file_list),
      data_hash = analysis_data_hash,
      caveats = c(
        paste(
          "Standard deviations and the M\u0101ori proportion are estimated",
          "from this cohort and supersede the prior figures, which came",
          "from nine M\u0101ori and fifty non-M\u0101ori patients."
        ),
        paste(
          "Both inputs carry uncertainty and are shown across their",
          "intervals. The resulting spread is a sensitivity range, not a",
          "confidence interval for power."
        ),
        paste(
          "A smaller standard deviation gives greater power, so the curve",
          "labelled lower is the upper edge of the band."
        ),
        paste(
          "The observed difference in mean DAOH90 was far smaller than the",
          "prior estimate, so the sample sizes implied here should be read",
          "alongside the observed effect rather than in isolation."
        ),
        paste(
          "The calculation compares means. Rank-based, quantile and",
          "ordinal analyses may have different power on this outcome."
        )
      )
    ),
    pattern = map(
      power_table_list,
      power_table_docx_file_list,
      power_plot_pdf_file_list
    ),
    format = "file"
  ),

  # ---- variable sets --------------------------------------------------------
  tar_target(plot_demographics_continuous_vars, c("age_years", "m3_score")),

  tar_target(
    plot_demographics_categorical_vars,
    c("gender", "priority.ethnicity.desc.L1", "arise_eligible")
  ),

  tar_target(
    plot_severity_continuous_vars,
    c(
      "news",
      "first_lactate",
      "first_sbp",
      "first_heart_rate",
      "first_resp_rate",
      "first_temperature"
    )
  ),

  tar_target(
    plot_severity_categorical_vars,
    c("triage_category", "first_avpu", "first_spo2_on_oxygen")
  ),

  tar_target(
    plot_infection_vars,
    c("primary_infection_site", "primary_growth_species")
  ),

  tar_target(
    plot_treatment_continuous_vars,
    c("time_to_first_abx", "iv_fluids_vol_before", "iv_fluids_vol_ed")
  ),

  tar_target(
    plot_treatment_categorical_vars,
    c(
      "first_antibiotic_grp",
      "first_antibiotics_appropriate",
      "primary_vasopressor_bolus",
      "primary_vasopressor_infusion"
    )
  ),

  tar_target(
    plot_outcome_vars,
    c("ed_disposition", "mort_in_hospital", "mort.30.day", "mort.90.day")
  ),

  # ==========================================================================
  # 1. Demographics
  # ==========================================================================
  tar_target(
    plot_demographics_continuous_list,
    c(
      list(
        plot_family = "demographics_continuous",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_continuous_summary_plot(
        dt = table_spec_data_list,
        vars = plot_demographics_continuous_vars,
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_demographics_continuous_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_demographics_continuous_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_continuous_list,
      device_ext = plot_device_ext
    ),
    pattern = map(
      plot_demographics_continuous_list,
      plot_theme_continuous_list
    ),
    format = "file"
  ),

  tar_target(
    plot_demographics_categorical_list,
    c(
      list(
        plot_family = "demographics_categorical",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_categorical_summary_plot(
        dt = table_spec_data_list,
        vars = setdiff(
          plot_demographics_categorical_vars,
          table_spec_dt$by_var
        ),
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_demographics_categorical_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_demographics_categorical_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = plot_scales_categorical_list,
      device_ext = plot_device_ext
    ),
    pattern = map(
      plot_demographics_categorical_list,
      plot_scales_categorical_list
    ),
    format = "file"
  ),

  # ==========================================================================
  # 2. Presenting severity
  # ==========================================================================
  tar_target(
    plot_severity_continuous_list,
    c(
      list(
        plot_family = "severity_continuous",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_continuous_summary_plot(
        dt = table_spec_data_list,
        vars = plot_severity_continuous_vars,
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_severity_continuous_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_severity_continuous_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_continuous_list,
      device_ext = plot_device_ext
    ),
    pattern = map(plot_severity_continuous_list, plot_theme_continuous_list),
    format = "file"
  ),

  tar_target(
    plot_severity_categorical_list,
    c(
      list(
        plot_family = "severity_categorical",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_categorical_summary_plot(
        dt = table_spec_data_list,
        vars = setdiff(plot_severity_categorical_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_severity_categorical_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_severity_categorical_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = plot_scales_categorical_list,
      device_ext = plot_device_ext
    ),
    pattern = map(plot_severity_categorical_list, plot_scales_categorical_list),
    format = "file"
  ),

  # ==========================================================================
  # 3. Infection source and microbiology
  # ==========================================================================
  tar_target(
    plot_infection_list,
    c(
      list(
        plot_family = "infection",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_categorical_summary_plot(
        dt = table_spec_data_list,
        vars = setdiff(plot_infection_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list,
        max_levels = 8L
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_infection_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_infection_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = plot_scales_categorical_list,
      device_ext = plot_device_ext
    ),
    pattern = map(plot_infection_list, plot_scales_categorical_list),
    format = "file"
  ),

  # ==========================================================================
  # 4. Treatments
  # ==========================================================================
  tar_target(
    plot_treatment_continuous_list,
    c(
      list(
        plot_family = "treatments_continuous",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_continuous_summary_plot(
        dt = table_spec_data_list,
        vars = plot_treatment_continuous_vars,
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_treatment_continuous_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_treatment_continuous_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_continuous_list,
      device_ext = plot_device_ext
    ),
    pattern = map(plot_treatment_continuous_list, plot_theme_continuous_list),
    format = "file"
  ),

  tar_target(
    plot_treatment_categorical_list,
    c(
      list(
        plot_family = "treatments_categorical",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_categorical_summary_plot(
        dt = table_spec_data_list,
        vars = setdiff(plot_treatment_categorical_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_treatment_categorical_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_treatment_categorical_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = plot_scales_categorical_list,
      device_ext = plot_device_ext
    ),
    pattern = map(
      plot_treatment_categorical_list,
      plot_scales_categorical_list
    ),
    format = "file"
  ),

  tar_target(plot_discrete_vars, c("nzdep2023_int")),

  tar_target(
    plot_deprivation_list,
    c(
      list(
        plot_family = "deprivation",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_discrete_summary_plot(
        dt = table_spec_data_list,
        vars = plot_discrete_vars,
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_deprivation_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_deprivation_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = list(plot_fill_scale_list),
      device_ext = plot_device_ext
    ),
    pattern = map(plot_deprivation_list, plot_fill_scale_list),
    format = "file"
  ),

  tar_target(daoh_plot_y_trans, "none"),
  tar_target(plot_mortality_fill_scale, summary_plot_mortality_fill_scale()),
  tar_target(
    plot_daoh_count_scale,
    summary_plot_count_scale(daoh_plot_y_trans)
  ),
  tar_target(plot_daoh_x_scale, summary_plot_daoh_x_scale(limits = NULL)),

  tar_target(
    plot_daoh_scales,
    list(plot_mortality_fill_scale, plot_daoh_count_scale, plot_daoh_x_scale)
  ),

  tar_target(
    plot_daoh_distribution_list,
    c(
      list(
        plot_family = "daoh_distribution",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_daoh_distribution_plot(
        dt = table_spec_data_list,
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_daoh_distribution_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_daoh_distribution_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = plot_daoh_scales,
      device_ext = plot_device_ext
    ),
    pattern = map(plot_daoh_distribution_list),
    format = "file"
  ),

  # ==========================================================================
  # 5. Outcomes
  # ==========================================================================
  tar_target(
    plot_outcome_list,
    c(
      list(
        plot_family = "outcomes",
        population_slug = table_spec_dt$population_slug,
        by_var = table_spec_dt$by_var,
        by_slug = table_spec_dt$by_slug
      ),
      build_categorical_summary_plot(
        dt = table_spec_data_list,
        vars = setdiff(plot_outcome_vars, table_spec_dt$by_var),
        by_var = table_spec_dt$by_var,
        labels = label_list
      )
    ),
    pattern = map(table_spec_dt, table_spec_data_list),
    iteration = "list"
  ),

  tar_target(
    plot_outcome_pdf_file_list,
    write_summary_plot_list(
      plot_list = plot_outcome_list,
      path = plot_output_directory_path,
      width_in = plot_width_in,
      plot_theme = plot_theme_categorical,
      plot_scales = plot_scales_categorical_list,
      device_ext = plot_device_ext
    ),
    pattern = map(plot_outcome_list, plot_scales_categorical_list),
    format = "file"
  ),

  ### Data outputs -------------------------------------------------------------

  tar_target(
    arise_sepsis_xlsx_file,
    {
      path <- file.path(
        output_directory_path,
        sprintf(
          "arise_sepsis_%s_%s.xlsx",
          format(Sys.time(), "%Y%m%d-%H%M"),
          analysis_data_hash
        )
      )
      writexl::write_xlsx(analysis_dt, path = path)
      path
    },
    format = "file"
  ),

  tar_target(
    arise_sepsis_eligibility_xlsx_file,
    {
      path <- file.path(
        output_directory_path,
        sprintf(
          "arise_sepsis_eligibility_%s_%s.xlsx",
          format(Sys.time(), "%Y%m%d-%H%M"),
          analysis_data_hash
        )
      )
      writexl::write_xlsx(eligibility_dt, path = path)
      path
    },
    format = "file"
  ),

  tar_target(
    analysis_data_hash,
    substr(digest::digest(as.data.frame(analysis_dt)), 1, 8)
  ),

  # ---- table folders, one per population -----------------------------------
  tar_target(
    table_readme_file_list,
    write_output_readme(
      path = file.path(
        table_output_directory_path,
        table_population_dt$population_slug
      ),
      title = paste("Tables:", table_population_dt$population_label),
      description = paste(
        "Descriptive tables for this population, stratified by ARISE",
        "eligibility and by prioritised ethnicity."
      ),
      files = grep(
        file.path(
          table_output_directory_path,
          table_population_dt$population_slug
        ),
        c(
          table_demographics_docx_file_list,
          table_severity_docx_file_list,
          table_infection_docx_file_list,
          table_treatment_docx_file_list,
          table_outcome_docx_file_list,
          daoh_boot_docx_file_list
        ),
        value = TRUE,
        fixed = TRUE
      ),
      population_label = table_population_dt$population_label,
      n = nrow(table_population_data_list),
      data_hash = analysis_data_hash,
      caveats = output_readme_caveats(
        "tables",
        table_population_dt$population_slug
      )
    ),
    pattern = map(table_population_dt, table_population_data_list),
    format = "file"
  ),

  # ---- plot folders --------------------------------------------------------
  tar_target(
    plot_readme_file_list,
    write_output_readme(
      path = file.path(
        plot_output_directory_path,
        table_population_dt$population_slug
      ),
      title = paste("Figures:", table_population_dt$population_label),
      description = "Descriptive figures for this population.",
      files = grep(
        file.path(
          plot_output_directory_path,
          table_population_dt$population_slug
        ),
        c(
          plot_demographics_continuous_pdf_file_list,
          plot_demographics_categorical_pdf_file_list,
          plot_severity_continuous_pdf_file_list,
          plot_severity_categorical_pdf_file_list,
          plot_infection_pdf_file_list,
          plot_treatment_continuous_pdf_file_list,
          plot_treatment_categorical_pdf_file_list,
          plot_outcome_pdf_file_list,
          plot_deprivation_pdf_file_list,
          plot_daoh_distribution_pdf_file_list
        ),
        value = TRUE,
        fixed = TRUE
      ),
      population_label = table_population_dt$population_label,
      data_hash = analysis_data_hash,
      caveats = c(
        output_readme_caveats("plots", table_population_dt$population_slug),
        output_readme_caveats("daoh")
      )
    ),
    pattern = map(table_population_dt),
    format = "file"
  ),

  # ---- regression ----------------------------------------------------------
  tar_target(
    regression_readme_file,
    write_output_readme(
      path = file.path(plot_output_directory_path, "regression"),
      title = "Regression figures",
      description = paste(
        "Exposure effect against quantile of DAOH, for each covariate set and",
        "population. Grouped figures cover a set of models; single-model",
        "figures cover one."
      ),
      files = c(
        regression_group_plot_pdf_file_list,
        regression_single_plot_pdf_file_list
      ),
      data_hash = analysis_data_hash,
      caveats = output_readme_caveats("regression")
    ),
    format = "file"
  ),

  tar_target(
    cohort_readme_file,
    write_output_readme(
      path = file.path(table_output_directory_path, "cohort"),
      title = "Cohort derivation",
      description = paste(
        "Attrition from the source audit dataset to each analysed population."
      ),
      files = attrition_table_docx_file,
      data_hash = analysis_data_hash,
      caveats = output_readme_caveats("cohort")
    ),
    format = "file"
  ),

  # Supplementary coding table
  tar_target(
    infection_code_ft,
    build_infection_code_ft(audit_diags_lookup_dt)
  ),
  tar_target(
    infection_code_docx_file,
    write_table(
      table = infection_code_ft,
      filename = "supp_infection_codes.docx",
      path = table_output_directory_path,
      caption = "ICD-10-AM infection code categories used at pre-screening",
      width_in = table_docx_width_in,
      font_size = table_docx_font_size
    ),
    format = "file"
  ),
)
