# Simulated hospital admissions

A simulated group of 5,000 patients who take a long-term medicine. No
real patients are included. It is used in
[`vignette("case-control", package = "tidyRANN")`](https://jkylearmstrong.github.io/tidyRANN/articles/case-control.md).

## Usage

``` r
admissions
```

## Format

A tibble with 5,000 rows and 6 columns:

- patient_id:

  Patient identifier.

- age:

  Age in years, from 40 to 85.

- sex:

  `"Female"` or `"Male"`.

- biomarker:

  A blood marker of disease severity, in arbitrary units centered
  near 0. Higher is worse.

- missed_doses:

  Whether the patient missed doses.

- admitted:

  Whether the patient was admitted to hospital.

## Source

Simulated with the
[pslongSim](https://github.com/jkylearmstrong/pslongSim) package. The
code is in `data-raw/admissions.R` in the source repository.

## Details

Older patients, men and patients with a high biomarker miss more doses,
and are also admitted more often for other reasons. Comparing admissions
between patients who did and did not miss doses therefore overstates the
effect of missing doses. Among patients with the same age, sex and
biomarker, missing doses doubles the odds of admission.

## Examples

``` r
admissions
#> # A tibble: 5,000 × 6
#>    patient_id   age sex    biomarker missed_doses admitted
#>    <chr>      <int> <fct>      <dbl> <lgl>        <lgl>   
#>  1 P0001         68 Female      0.84 FALSE        FALSE   
#>  2 P0002         72 Female      1.27 TRUE         FALSE   
#>  3 P0003         77 Female     -0.47 TRUE         FALSE   
#>  4 P0004         84 Male        1.19 TRUE         TRUE    
#>  5 P0005         66 Female     -1.29 FALSE        FALSE   
#>  6 P0006         83 Male        1.02 TRUE         TRUE    
#>  7 P0007         75 Female     -1.11 FALSE        FALSE   
#>  8 P0008         44 Female      0.64 FALSE        FALSE   
#>  9 P0009         70 Male        1.14 TRUE         FALSE   
#> 10 P0010         83 Female     -0.48 FALSE        FALSE   
#> # ℹ 4,990 more rows
```
