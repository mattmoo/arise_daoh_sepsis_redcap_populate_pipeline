# Statistical Methods

*Draft. Bracketed items marked TODO need a detail before circulation.*

## Study design and data sources

This is a retrospective cohort study of adults presenting to the Emergency Department of Te Toka Tumai Auckland with severe sepsis, identified from a clinical audit dataset and linked to national collections. The source extract comprised ED presentations identified by the Te Toka Tumai sepsis audit \[TODO: state how the audit extract was defined\], screened against routinely collected data and then by structured chart review recorded in REDCap.

Linked data comprised the National Minimum Dataset (NMDS) for public hospital admissions, the National Non-Admitted Patient Collection (NNPAC), and the Mortality Collection for date of death. Linkage was by encrypted National Health Index. Socioeconomic position was assigned from the NZDep2023 index of socioeconomic deprivation (University of Otago, Wellington), using the published domicile-level file (`NZDep2023_WgtAvDom`). There is no direct concordance between 2017-defined health domiciles and any 2023 geography; the index developers instead used unit-record data to calculate a weighted average NZDep2023 score for each 2017 domicile area, and the decile from that file was used here. Each patient's four-digit domicile code was taken from the patient-level file of the Ministry of Health extract and linked to this file. The extract does not record domicile at the index event, so the code assigned may not reflect residence at the time of presentation. Because NZDep2023 is constructed at Statistical Area 1 level, a domicile-level average assigns every resident of a domicile the same value and introduces misclassification, particularly in domiciles that are heterogeneous in deprivation. Deprivation results should be read with this in mind.

Ethnicity was assigned using the standard prioritised approach and reported at Level 1. European, Middle Eastern/Latin American/African, Other ethnicity and residual categories were combined into a single European/Other category because of small numbers outside European. Māori versus non-Māori is additionally reported as a binary grouping, given the study's focus.

## Populations

Two nested populations are analysed.

1.  

2.  **All severe sepsis**: presentations meeting all pre-screening and records screening criteria (n = 263).

3.  

4.  **ARISE-eligible**: the subset additionally meeting the ARISE FLUIDS eligibility criteria (n = 124).

5.  

Pre-screening, from routinely collected data, excluded presentations that were not admitted (no NMDS event), patients aged under 18, inter-hospital transfers, presentations with no lactate recorded or with all lactate results within six hours below 2.0 mmol/L, and admissions without an infection diagnosis code in the primary or first secondary position. Infection codes were a prespecified list of 52 ICD-10-AM three-character categories covering sepsis (A40, A41), other bacterial, viral, fungal and protozoal infections, infectious agents coded as the cause of disease elsewhere (B95 to B98), urinary tract infection (N39), post-procedural and post-infusion infection (T80, T81, T88), shock (R57) and systemic inflammatory response syndrome (R65) (listed in the supplementary material).

Of 27,404 presentations identified by the audit search, 2,505 passed pre-screening.

Records screening, by chart review, excluded hospital transfers not identified in pre-screening, presentations that were not ED visits, presentations in which infection was not suspected or its status was not recorded, and patients whose systolic blood pressure was 90 mmHg or above after one litre of intravenous fluid.

ARISE FLUIDS eligibility additionally excluded hypotension not due to sepsis, requirement for immediate surgery, severe cardiac failure, end-stage renal failure or other comorbidity precluding fluids or vasopressors, diabetic ketoacidosis or severe gastroenteritis requiring large fluid volumes, a ceiling of care excluding ICU, imminent or inevitable death, and underlying disease with death likely within 90 days.

Attrition from the source cohort to each population is reported in a flow diagram following CONSORT conventions.

## Outcome

The primary outcome is days alive and out of hospital to 90 days (DAOH90), calculated over a 90-day window beginning on the day of index ED presentation (day 0) and ending on day 89.

Day counting follows these rules:

- 

- Any part of a calendar day spent in hospital counts that whole day as an in-hospital day.

- 

- Any part of a calendar day after death counts that whole day as dead.

- 

- Day 0 counts as an in-hospital day.

- 

- Death takes precedence over hospitalisation on the day of death.

- 

Days in hospital, days dead and DAOH therefore sum to 90 for every patient. Readmissions within the window, including those to other facilities, are captured through NMDS and contribute to days in hospital.

Mortality at 30 and 90 days includes deaths up to and including day 30 and day 90 after ED presentation (day 0); the DAOH90 window spans days 0 to 89. In-hospital mortality refers to death during the index admission.

## Comorbidity

Multimorbidity was quantified using the M3 index, a New Zealand index constructed from log hazard ratios for one-year mortality across 61 chronic conditions and validated against the Charlson and Elixhauser indices in the national adult population.

**Limitation.** The M3 index was developed using diagnoses recorded in the five years preceding a fixed calendar index date, in a population with no index admission. In this study no lookback period was available, so the index was computed from all diagnoses coded during the index admission. The resulting score is best interpreted as comorbidity coded during the index admission rather than as pre-existing multimorbidity. It will undercount chronic conditions not relevant to the care of that admission, and coding depth scales with length of stay, which is also a determinant of DAOH. M3 is therefore included as a covariate but its coefficient is not interpreted.

## Descriptive analysis

Continuous variables are summarised as mean (SD) where approximately symmetric, and median \[25th, 75th percentile\] where skewed; the choice was prespecified per variable rather than made after inspection. NEWS, NZDep2023 decile, lactate, M3 score and DAOH90 are among those summarised as median \[IQR\]. Categorical variables are summarised as n (%), with missing values shown as an explicit category.

Summaries are presented for each population, and within each population by ARISE eligibility (all severe sepsis only), by prioritised ethnicity, and by Māori versus non-Māori.

Comparisons by ARISE eligibility are presented without p-values, because differences in variables forming part of the eligibility criteria are guaranteed by construction. Comparisons by ethnicity are accompanied by p-values from the Wilcoxon rank-sum test (two groups) or Kruskal-Wallis test (more than two groups) for continuous variables, and Fisher's exact test with Monte Carlo simulated p-values (100,000 replicates) for categorical variables. These are descriptive, unadjusted for multiplicity, and not interpreted as tests of hypotheses (see Interpretation and multiplicity).

For DAOH90, central tendency and dispersion are reported as the mean, standard deviation and standard error of the mean, together with the median and the 10th, 25th, 75th and 90th percentiles. Quantiles use the median-unbiased definition (type 8).

Confidence intervals for all DAOH summary statistics are obtained by bias-corrected and accelerated (BCa) bootstrap with 10,000 resamples. No interval is reported where a group has fewer than 20 patients, where the statistic is invariant across resamples, where the bias-correction or acceleration constants are not computable, or where the interval endpoints fall at the extreme order statistics of the bootstrap distribution. Such cells are marked. This occurs for the lower quantiles of DAOH because a substantial proportion of patients have zero days at home; the proportion at zero is reported alongside as the more informative quantity.

## Regression models

The distribution of DAOH is strongly left-skewed with a large point mass at zero and a ceiling at 90. No single conditional-mean model describes it well, so two complementary specifications are fitted.

**Linear regression** estimates differences in the conditional mean of DAOH. The mean is the quantity a trial would target, so it is reported despite the distributional violations.

**Quantile regression** estimates differences in specified quantiles of the conditional DAOH distribution. Quantiles are reported at tau = 0.10, 0.25, 0.50, 0.75 and 0.90 in tables and text, and across a grid of tau from 0.05 to 0.95 in steps of 0.05 in figures.

Each model is a complete-case analysis of the variables it contains, so the analysed sample can differ slightly between models; the n for each model is reported.

### Zero inflation and the lower quantiles

All quantiles are fitted. Where tau is at or below the proportion of patients with zero DAOH in every group, each group's tau-th quantile is zero, so the contrast is zero apart from a residual of less than one day introduced by the dither; this reflects the shared floor rather than similarity of outcomes. Figures shade this region, and a lighter band marks the range between the smallest and largest group-specific proportions at zero, where one group has left the floor and another has not. The point at which the contrast departs from zero therefore reflects the difference between groups in the proportion with no days at home. Proportions at zero are computed in the sample analysed by each model, separately for each exposure, and reported alongside the quantile estimates; table entries in the shared-floor region are marked.

### Dithering

Because DAOH is integer-valued and heavily tied, the quantile regression objective function is degenerate. The outcome is dithered by adding U(0, 1) noise before fitting, following Machado and Santos Silva. A single dither is drawn once per patient when DAOH is derived, and the same dithered value is used by every quantile regression model. Differences between quantiles, between rungs of the covariate ladder and between reporting groups are therefore not confounded by different perturbations of the outcome. Because the dither lies in \[0, 1), it preserves the ordering of distinct DAOH values, and a fitted quantile of the dithered outcome maps back to the integer scale by taking its floor. Linear models are fitted to the undithered outcome.

### Interpretation of quantile contrasts

In unadjusted models comparing two groups, a quantile contrast is the difference between the groups' tau-th quantiles of DAOH. In adjusted models it is the difference in the conditional tau-th quantile, holding covariates fixed, averaged over the analysed sample. Because quantiles do not average, this is not the difference between the groups' unconditional quantiles. Neither is it the effect of the exposure on patients who happen to sit at that quantile, and neither is interpreted as such.

### Covariate ladder and reporting groups

Models are fitted as a sequence in which each step adds a block of covariates, so that changes in the exposure estimate across the sequence are interpretable as the contribution of that block:

|  |  |  |  |  |  |  |
|----|----|----|----|----|----|----|
|  |  |  |  |  |  |  |
|  | Model |  | Covariates |  | Rationale |  |
|  |  |  |  |  |  |  |
|  | m0 |  | Exposures only |  | Unadjusted association |  |
|  |  |  |  |  |  |  |
|  | m1 |  | \+ age, gender |  | Demography |  |
|  |  |  |  |  |  |  |
|  | m2 |  | \+ NZDep2023 decile, M3 index |  | Socioeconomic position and comorbidity |  |
|  |  |  |  |  |  |  |
|  | m3_news |  | \+ NEWS |  | Physiological severity at presentation |  |
|  |  |  |  |  |  |  |
|  | m3_comp |  | m2 + systolic BP, heart rate, respiratory rate, temperature, SpO2, AVPU |  | Severity decomposed; substitutes for NEWS rather than adding to it |  |
|  |  |  |  |  |  |  |
|  | m4 |  | m3_news + lactate |  | Perfusion, beyond what NEWS captures |  |
|  |  |  |  |  |  |  |
|  | m5 |  | m3_news + triage category |  | Care process; see triage-adjusted analysis below |  |
|  |  |  |  |  |  |  |

Age, NZDep2023 decile, NEWS, the vital signs and lactate enter linearly. M3 enters as a restricted cubic spline with three knots, following the recommendation of the index developers that its relationship with outcome is not assumed linear. AVPU is entered as alert versus not alert. Triage category is entered with categories 3 and 4 combined because of sparse cells, and "not available" treated as missing. Vital signs are the first recorded values, and lactate is the first result within six hours of presentation.

Results are reported in three groups.

**Covariate ladder (primary).** Models m0 to m4, including m3_comp. This is the main results table and figure. Because m3_comp substitutes the individual vital signs for the NEWS summary rather than adding to it, it is presented alongside the others for comparison rather than as a further step in the sequence.

**Severity specification.** Models m3_news and m3_comp side by side. This asks whether the parsimonious severity adjustment (NEWS, one degree of freedom) captures the severity information relevant to DAOH, or whether the decomposed adjustment (six vital sign terms) changes the exposure estimate materially. A substantial difference would indicate that NEWS is discarding information that matters for this outcome; a negligible difference supports the parsimonious specification, which is the preferable one at this sample size.

**Triage-adjusted analysis.** Models m3_news and m5, reported separately from the main results. Triage category plausibly lies on the causal pathway from ethnicity to outcome: if patients of some ethnic groups are assigned less urgent triage categories, triage is a mechanism rather than a confounder. Adjusting for it yields a direct effect conditional on triage, which is a different estimand from the total effect estimated in the main analysis, and the two are not comparable as though they were adjacent steps in the ladder. The pair is presented so that the change on adding triage can be read directly, with the distinction stated in the table caption. Attenuation of the ethnicity estimate on adding triage is consistent with, but not proof of, differential triage contributing to the difference in outcome; formal mediation analysis is not attempted at this sample size.

In the ARISE-eligible population, which is roughly half the size of the full cohort, models are restricted to m0, m1, m2, m3_news and m4. The decomposed severity model (m3_comp) and the triage-adjusted model (m5) are not fitted there.

### Exposures and estimands

Two exposures are examined:

- 

- **ARISE eligibility**, examined in the full cohort only, addressing whether the trial's eligibility criteria select a group with different outcomes from the wider severe sepsis population.

- 

- **Prioritised ethnicity**, examined in both populations.

- 

In the full cohort both exposures enter every model together. Exposure effects are reported as average marginal contrasts, obtained by g-computation: predictions are generated for each patient under each exposure level and averaged over the observed covariate distribution of the analysed sample. This standardisation weights each patient equally, in contrast to evaluation at a synthetic reference profile, which would give equal weight to strata of very different size. For ARISE eligibility the contrast is eligible minus not eligible.

Ethnicity contrasts are expressed relative to the **total population average** rather than to a single reference ethnic group, so that no group is positioned as the standard against which others are compared.

The population average is the mean of the group-specific standardised predictions, weighted by each group's share of the analysed sample. The alternative, an unweighted mean of the group-specific means, would give a stratum of a dozen patients the same influence as one of a hundred and thirty-six, reintroducing the equal-weighting problem that standardisation over the observed covariate distribution is chosen to avoid. For quantile models the population average is therefore a weighted mean of group quantiles, not the quantile of the pooled distribution.

Contrasts against a total-population reference are not independent of one another: they share a comparator computed from all groups, so the deviation for the largest group is close to zero by construction and the estimates are correlated across groups. They are interpreted as each group's position relative to the population, not as a set of independent pairwise comparisons.

Full coefficient tables, and average marginal effects for every covariate, are reported as supplementary material. Covariate effects are not interpreted.

### Uncertainty

Confidence intervals for exposure contrasts from the linear models, and from the quantile models at the primary quantiles, use a nonparametric bootstrap with 1,000 resamples of patients and percentile intervals. These are the estimates reported in tables and text. Two conditioning choices are stated. The bootstrap refits quantile models to the already-dithered outcome, so intervals are conditional on the single dither rather than incorporating dither variation. The group weights defining the population-average reference are fixed at their observed values rather than re-estimated in each resample. The reference is therefore a population of the observed ethnic composition, treated as fixed, and the intervals do not reflect sampling variation in the group proportions. Because a shift of a few percentage points in a group's share moves the reference by a fraction of a day when group means differ by around ten days, this omission is expected to be small relative to the width of the contrast intervals.

Across the tau grid, which is used only to display the shape of the effect in figures, intervals are obtained by the delta method from a covariance matrix estimated by the xy-pair bootstrap (500 resamples). Two approximations are involved and are stated here rather than implied. First, the default analytic covariance for quantile regression depends on an estimate of the sparsity function, the local density of the response at the fitted quantile; this estimate failed for a substantial proportion of the grid in this dataset, so a bootstrapped covariance is used in its place. Second, a delta-method interval is a normal approximation, and for quantile contrasts on a bounded, zero-inflated outcome at this sample size the sampling distribution is not symmetric. Grid intervals are therefore indicative of the shape of the effect rather than a basis for inference. Figures show the grid intervals as a band and the bootstrap intervals at the primary quantiles as separate points with interval bars. The linear model estimate and its interval are drawn as a horizontal reference band in each panel.

Coefficient tables and covariate marginal effects use HC3 heteroscedasticity-consistent standard errors for linear models and the bootstrapped covariance above for quantile models, with delta-method intervals for the marginal effects.

Two quantile regression diagnostics are recorded and flagged wherever the affected estimates are reported.

A **non-unique solution** means the objective function has a flat region, so an interval of coefficient vectors fits equally well and the reported value is one vertex of that interval. This is expected with a heavily tied outcome. The estimate remains a valid regression quantile, but it is not the only one, and flagged estimates are marked in tables.

**Non-positive sparsity estimates** indicate that the local density of the response at the fitted quantile could not be estimated for some observations. This affects analytic standard errors, but not the coefficient itself. It is the reason a bootstrapped covariance is used for the grid.

## Power for a future sub-study

The protocol's stated purpose is to inform a sub-study of whether trial participation reduces inequities in outcome. Power is calculated for two estimands, in each population.

1.  

2.  **Difference**: the difference in mean DAOH90 between Māori and non-Māori participants. This corresponds to the present study's secondary objective.

3.  

4.  **Interaction**: the difference in differences, that is the reduction in the Māori/non-Māori gap among trial participants relative to a comparison group of comparable patients treated outside the trial. This is the estimand most directly implied by the sub-study aim, but it is not specified in the protocol and is presented as exploratory. The comparison group is taken to be eligible patients who are not enrolled. With an expected enrolment rate of 40% to 50%, it would be 1 to 1.5 times the size of the trial sample; the calculation uses equal sizes, the conservative end of that range. The comparison group is assumed to have the same proportion of Māori patients as the trial; if Māori are enrolled at a lower rate, the trial's Māori cell will be smaller and power lower than shown.

5.  

Power is computed for a two-sided t-test at alpha = 0.05 using the noncentral t distribution, with the unequal-variance standard error and Welch-Satterthwaite degrees of freedom. Each cell's variance is taken from the Māori or non-Māori standard deviation of DAOH90 observed in the cohort; a pooled standard deviation is not used because, with unequal cell sizes, it would be dominated by the large non-Māori cells. For the interaction, the two Māori cells share the Māori standard deviation and the two non-Māori cells the non-Māori standard deviation, and the standard error includes all four cells. For equal cells and standard deviations this doubles the standard error of the simple difference, so roughly four times the sample is needed for the same effect, and the penalty is larger when the Māori cells are small. Power is reported for total sample sizes from 100 to 2,000 and effects of 5, 7, 10 and 15 days, and the effect detectable with 80% power is reported at each sample size, with the planned trial size of 300 marked. Configurations giving any cell fewer than 10 patients are not reported.

The inputs (the two standard deviations and the proportion of Māori patients) are all estimated from a few dozen Māori patients. Rather than combining their marginal confidence intervals, patients are resampled (2,000 resamples), all three are recomputed from each resample, and power is recalculated, so that their dependence is carried through. The 2.5th and 97.5th percentiles of the resulting power values form the reported interval.

Three caveats apply. The interval is conditional on the true effect being exactly the stated value; averaging over a prior on the effect would give assurance, which is a different quantity and is not computed. The calculation assumes approximate normality of each cell mean; with the point mass at zero and the ceiling at 90, power at the smaller Māori cell sizes is likely to be somewhat overstated, and the bootstrap propagates rather than corrects that bias. The calculations are unadjusted; covariate adjustment would be expected to improve precision modestly.

## Interpretation and multiplicity

This is a feasibility study intended to characterise the population and to inform the analysis plan of the ARISE FLUIDS trial. The regression models are estimation rather than hypothesis testing: contrasts are reported with confidence intervals, no adjustment is made for multiplicity, and no threshold for statistical significance is applied.

For the same reason, comparisons across ethnic groups, including the descriptive p-values above, are not adjusted for multiple comparisons. Group sizes for Māori and Asian patients are small, and estimates for these groups carry wide intervals; they are reported to inform trial planning and equity monitoring rather than to support inference about ethnic differences in outcome.

## Reproducibility of randomised components

Five components of the analysis are stochastic: the dither applied to the outcome before quantile regression, the bootstrap for DAOH summary statistics, the bootstrap for exposure contrasts, the bootstrap for the covariance matrices underlying the grid intervals, and the resampling for power. All are seeded deterministically by the pipeline (each `targets` target and branch has a fixed seed), so re-running reproduces the reported values exactly. Because all quantile models share one dither, a different draw would shift them together. That variation was not quantified; since the dither moves each observation by less than one day, it is expected to be small relative to the reported intervals.

## Software

Analyses were conducted in R version 4.6.2, using a `targets` pipeline with package versions recorded by `renv`. Quantile regression used `quantreg`, heteroscedasticity-consistent standard errors `sandwich`, marginal effects `marginaleffects` with bootstrapping via `rsample`, the DAOH summary bootstrap `boot`, M3 scoring `comorbidity`, and tables `gtsummary`, `flextable` and `modelsummary`. Analysis code is available at \[TODO\].

## Known limitations to state

- 

- No comorbidity lookback period (see above).

- 

- Deprivation assigned at domicile rather than SA1 level, from the domicile on the patient file rather than at the index event.

- 

- Time to clinician assessment was not available in the extract; time to triage is reported in its place and is not equivalent.

- 

- In-hospital death is captured for the index event only and will undercount deaths occurring during a subsequent readmission within 90 days. Such deaths are still captured by 30- and 90-day mortality and by DAOH.

- 

- Chart review was incomplete for \[TODO: copy n from the Missing rows of the treatment tables\] patients, so denominators for treatment variables differ from those for demographic and outcome variables.

- 

- Power calculations treat DAOH90 cell means as approximately normal, which is optimistic for the small Māori cells.

- 

- Intervals for ethnicity contrasts against the population average treat the observed ethnic composition as fixed, so they omit the (small) uncertainty in the group proportions that define the reference.

-