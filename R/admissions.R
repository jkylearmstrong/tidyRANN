#' Simulated hospital admissions
#'
#' A simulated group of 5,000 patients who take a long-term medicine. No real
#' patients are included. It is used in
#' `vignette("case-control", package = "tidyRANN")`.
#'
#' Older patients, men and patients with a high biomarker miss more doses, and
#' are also admitted more often for other reasons. Comparing admissions between
#' patients who did and did not miss doses therefore overstates the effect of
#' missing doses. Among patients with the same age, sex and biomarker, missing
#' doses doubles the odds of admission.
#'
#' @format A tibble with 5,000 rows and 6 columns:
#' \describe{
#'   \item{patient_id}{Patient identifier.}
#'   \item{age}{Age in years, from 40 to 85.}
#'   \item{sex}{`"Female"` or `"Male"`.}
#'   \item{biomarker}{A blood marker of disease severity, in arbitrary units
#'     centered near 0. Higher is worse.}
#'   \item{missed_doses}{Whether the patient missed doses.}
#'   \item{admitted}{Whether the patient was admitted to hospital.}
#' }
#' @source Simulated with the
#'   [pslongSim](https://github.com/jkylearmstrong/pslongSim) package. The code
#'   is in `data-raw/admissions.R` in the source repository.
#' @examples
#' admissions
"admissions"
