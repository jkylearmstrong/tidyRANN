# Example: a matched case-control study

``` r

library(tidyRANN)
library(dplyr)
```

Does missing doses of a medicine raise the risk of being admitted to
hospital? This example answers that with a matched case-control study:
each admitted patient (a case) is compared with similar patients who
were not admitted (the controls).

`admissions` has 5,000 simulated patients. The data come from the
[pslongSim](https://github.com/jkylearmstrong/pslongSim) package, but
are included here, so you don’t need to install it. Because they are
simulated, the right answer is known: among similar patients, missing
doses **doubles** the odds of admission.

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

## Why match?

Patients who missed doses were admitted much more often:

``` r

crude <- table(
  missed_doses = admissions$missed_doses,
  admitted = admissions$admitted
)
crude
#>             admitted
#> missed_doses FALSE TRUE
#>        FALSE  3101  195
#>        TRUE   1425  279

# Odds ratio
crude["TRUE", "TRUE"] * crude["FALSE", "FALSE"] /
  (crude["TRUE", "FALSE"] * crude["FALSE", "TRUE"])
#> [1] 3.113555
```

That odds ratio is well above 2. The two groups differ in other ways
too: patients who miss doses are older, more often men, and have a
higher biomarker, and all of these raise the risk of admission by
themselves.

``` r

admissions |>
  summarise(
    age = mean(age),
    male = mean(sex == "Male"),
    biomarker = mean(biomarker),
    .by = missed_doses
  )
#> # A tibble: 2 × 4
#>   missed_doses   age  male biomarker
#>   <lgl>        <dbl> <dbl>     <dbl>
#> 1 FALSE         60.6 0.469    -0.144
#> 2 TRUE          66.0 0.538     0.373
```

## Match the cases to controls

Split the patients, and look for up to four controls for each case,
matched on age, sex and biomarker:

``` r

cases <- filter(admissions, admitted)
controls <- filter(admissions, !admitted)

fit <- nn2_fit(
  controls,
  cols = c(age, sex, biomarker),
  k = 4,
  scale = TRUE,
  radius = 0.25,
  replace = FALSE
)
matches <- tidy(fit, newdata = cases)
matches
#> # A tibble: 1,611 × 4
#>    .query_id .neighbor .data_id .distance
#>        <int>     <int>    <int>     <dbl>
#>  1         1         1     2519    0.114 
#>  2         1         2     1517    0.221 
#>  3         2         1     1439    0.114 
#>  4         3         1     2635    0.0760
#>  5         3         2       77    0.0778
#>  6         3         3      991    0.151 
#>  7         3         4     3442    0.151 
#>  8         4         1     2777    0.0570
#>  9         4         2      746    0.0806
#> 10         4         3     4491    0.0856
#> # ℹ 1,601 more rows
```

- `scale = TRUE` puts age and the biomarker on the same footing.
- `radius = 0.25` rules out controls that are more than a quarter of a
  standard deviation away. It also makes the match on sex exact, because
  a different sex adds 1 to the squared distance.
- `replace = FALSE` uses each control at most once.
- `missed_doses` is left out on purpose. It is what we want to compare,
  so it must not influence which controls are chosen.

Look at a few matches side by side:

``` r

match_table(fit, newdata = cases) |>
  select(.query_id, .distance, starts_with(c("age", "sex", "biomarker"))) |>
  head(8)
#> # A tibble: 8 × 8
#>   .query_id .distance age_query age_neighbor sex_query sex_neighbor
#>       <int>     <dbl>     <int>        <int> <fct>     <fct>       
#> 1         1    0.114         84           83 Male      Male        
#> 2         1    0.221         84           82 Male      Male        
#> 3         2    0.114         83           82 Male      Male        
#> 4         3    0.0760        68           67 Male      Male        
#> 5         3    0.0778        68           69 Male      Male        
#> 6         3    0.151         68           66 Male      Male        
#> 7         3    0.151         68           66 Male      Male        
#> 8         4    0.0570        57           57 Male      Male        
#> # ℹ 2 more variables: biomarker_query <dbl>, biomarker_neighbor <dbl>
```

## Check the matches

Not every case finds four controls that are close enough:

``` r

matched_cases <- augment(fit, newdata = cases)
count(matched_cases, .n_neighbors)
#> # A tibble: 5 × 2
#>   .n_neighbors     n
#>          <int> <int>
#> 1            0    10
#> 2            1    33
#> 3            2    53
#> 4            3    40
#> 5            4   338
```

The cases without any control drop out of the study, so check who they
are. The result does not apply to patients like them:

``` r

matched_cases |>
  mutate(matched = .n_neighbors > 0) |>
  summarise(
    n = n(),
    age = mean(age),
    male = mean(sex == "Male"),
    biomarker = mean(biomarker),
    .by = matched
  )
#> # A tibble: 2 × 5
#>   matched     n   age  male biomarker
#>   <lgl>   <int> <dbl> <dbl>     <dbl>
#> 1 TRUE      464  70.4 0.584     0.570
#> 2 FALSE      10  73.1 0.7       2.80
```

Next, put the matched patients in one table. Each case and its controls
form a set:

``` r

study <- bind_rows(
  cases |> mutate(set = row_number()),
  controls[matches$.data_id, ] |> mutate(set = matches$.query_id)
) |>
  # Leave out cases without a control
  filter(set %in% matches$.query_id)
```

The standardized mean difference shows how far apart cases and controls
are, in standard deviations. Values below 0.1 are usually taken as good
balance. Sets differ in size, so controls are weighted to count as one
patient per set:

``` r

compared <- function(data) {
  cbind(
    age = data$age,
    male = data$sex == "Male",
    biomarker = data$biomarker
  )
}
# The same spread is used before and after matching
spread <- apply(compared(admissions), 2, sd)

smd <- function(data, weight = rep(1, nrow(data))) {
  x <- compared(data)
  case <- data$admitted
  case_mean <- colMeans(x[case, ])
  control_mean <- apply(x[!case, ], 2, weighted.mean, w = weight[!case])
  (case_mean - control_mean) / spread
}

study <- add_count(study, set, admitted, name = "n_same")
round(rbind(before = smd(admissions), after = smd(study, 1 / study$n_same)), 3)
#>          age  male biomarker
#> before 0.664 0.207     0.608
#> after  0.005 0.000     0.007
```

## Estimate the effect

The analysis has to respect the matching, so patients are only compared
within their own set. Conditional logistic regression does that:

``` r

library(survival)

model <- clogit(admitted ~ missed_doses + strata(set), data = study)
exp(cbind(odds_ratio = coef(model), confint(model)))
#>                  odds_ratio    2.5 %   97.5 %
#> missed_dosesTRUE   1.908196 1.533759 2.374045
```

The estimate is now close to 2, the value used to simulate the data.

## Before you use this on real data

- Matching only removes differences in the columns you match on. Here
  they are all there is, but real patients differ in ways that were not
  measured.
- Match on things that come before the exposure. Matching on something
  the exposure changes can hide part of its effect.
- These controls are patients who were never admitted. If patients are
  followed over time, it is often better to choose each case’s controls
  among those still at risk when the case was admitted.
- The analysis does not adjust for the small differences that remain in
  a set. You can add the matching variables to the model to do so.
