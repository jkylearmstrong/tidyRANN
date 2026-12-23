# Simulate the `admissions` data with pslongSim, which is not on CRAN:
# install.packages(
#   "pslongSim",
#   repos = c("https://jkylearmstrong.r-universe.dev", getOption("repos"))
# )
# Written with pslongSim 0.3.9.

n_patients <- 5000

patients <- pslongSim::generate_patient_data_demographic(
  num_patients = n_patients,
  seed = 2026,
  n_cohorts = 1,
  age_range = c(40, 85)
)

visit <- pslongSim::generate_longitudinal_data(
  patients,
  num_visits = 1,
  seed = 2026,
  trt_map = pslongSim::define_treatment_map(levels(patients$Treatment)),
  # Older patients, men and patients with a high biomarker miss more doses
  adherence_model = list(
    intercept = 2.8,
    age = -0.03,
    male = -0.3,
    time_trend = 0,
    lag_comp = 0,
    se_effect = 0,
    biomarker_effect = -0.5
  ),
  sd_adherence_re = 0,
  # They are also admitted more often, whether or not they miss doses. Among
  # similar patients, missing doses doubles the odds of admission.
  outcome_type = "binary",
  outcome_model = list(
    intercept = -5.6,
    adherence = -log(2),
    se_effect = 0,
    biomarker_effect = 0.6,
    time_trend = 0,
    sd_subject = 0,
    sd_error = 0
  ),
  non_linear_feature = TRUE,
  nonlin_coefs = c("I(0.05 * Age)" = 1, "I(0.4 * GenderMale)" = 1)
)

admissions <- tibble::tibble(
  patient_id = visit$PatientID,
  age = as.integer(visit$Age),
  sex = factor(ifelse(visit$GenderMale == 1, "Male", "Female")),
  biomarker = round(visit$Biomarker, 2),
  missed_doses = visit$Compliant == 0,
  admitted = visit$Outcome == 1
)

usethis::use_data(admissions, overwrite = TRUE)
