---
output: github_document
---

<!-- README.md is generated from README.Rmd. Please edit that file -->



# tidyRANN

<!-- badges: start -->
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![CRAN status](https://www.r-pkg.org/badges/version/tidyRANN)](https://CRAN.R-project.org/package=tidyRANN)
<!-- badges: end -->

The goal of tidyRANN is to ...

## Installation

You can install the development version of tidyRANN like so:

``` r
# FILL THIS IN! HOW CAN PEOPLE INSTALL YOUR DEV PACKAGE?
```

## Example


``` r
library('dplyr')
#> 
#> Attaching package: 'dplyr'
#> The following objects are masked from 'package:stats':
#> 
#>     filter, lag
#> The following objects are masked from 'package:base':
#> 
#>     intersect, setdiff, setequal, union
library('tidyRANN')
```



``` r
n_cases <- sample(3:7,  size = 1, replace = FALSE)
n_controls <- 10^(sample(5:6,  size = 1, replace = FALSE))
num_neighbors = sample(3:5,  size = 1, replace = FALSE)
```


``` r
# Generate some example data
case_data <- data.frame(
  id = 1:n_cases,
  feature1 = runif(n_cases),
  feature2 = runif(n_cases),
  feature3 = rnorm(n_cases),
  feature4 = rnorm(n_cases, mean = 2, sd = 0.5),
  feature5 = runif(n_cases),
  feature6 = rpois(n_cases, lambda=2)
)
```



``` r
# Create a specific case out of an old one 
the_one <- case_data %>%
  filter(id == 1) %>%
  mutate(feature1 = 0) %>%
  mutate(feature2 = 1) %>%
  mutate(feature3 = .5) %>%
  mutate(feature4 = 2*pi) %>%
  mutate(feature5 = .75) %>%
  mutate(feature6 = 42)

# Remove the old and put our specific case back in cases
case_data <- case_data %>%
  filter(id != 1) %>%
  bind_rows(the_one) %>%
  arrange(id)
```


``` r
# Generate some example control data
control_data <- data.frame(
  id = 1:n_controls,
  feature1 = runif(n_controls),
  feature2 = runif(n_controls),
  feature3 = rnorm(n_controls),
  feature4 = rnorm(n_controls, mean = 2, sd = 0.5),
  feature5 = runif(n_controls),
  feature6 = rpois(n_controls, lambda=2)
)

# Replace a control item with our specific case
control_data <- control_data %>%
  filter(id != 1) %>%
  bind_rows(the_one) %>%
  arrange(id)
```


``` r
# Find the nearest neighbors

matched_controls <- nn2_tibble(
  case_data, control_data,
  num_neighbors = 3,
  features = c("feature1", "feature2", "feature3", "feature4", "feature5", "feature6"),
)
#> New names:
#> New names:
#> • `` -> `...1`
#> • `` -> `...2`
#> • `` -> `...3`
```


``` r
# our specific case is in both decks because we placed him there 

matched_controls %>%
  filter(.case_id == 1 | .control_id == 1) %>%
  filter(id == 1) %>%
  filter(.distance == 0) %>%
  glimpse()
#> Rows: 1
#> Columns: 11
#> $ .case_id      <int> 1
#> $ .match_number <int> 1
#> $ .control_id   <int> 1
#> $ .distance     <dbl> 0
#> $ id            <int> 1
#> $ feature1      <dbl> 0
#> $ feature2      <dbl> 1
#> $ feature3      <dbl> 0.5
#> $ feature4      <dbl> 6.283185
#> $ feature5      <dbl> 0.75
#> $ feature6      <dbl> 42
```


``` r
matched_controls 
#> # A tibble: 15 × 11
#>    .case_id .match_number .control_id .distance    id feature1 feature2 feature3 feature4
#>       <int>         <int>       <int>     <dbl> <int>    <dbl>    <dbl>    <dbl>    <dbl>
#>  1        1             1           1    0          1   0        1         0.5       6.28
#>  2        1             2        8240   32.3     8240   0.922    0.151    -0.508     2.58
#>  3        1             3       68691   33.2    68691   0.737    0.666     1.44      2.88
#>  4        2             1       55312    0.107  55312   0.143    0.885    -0.200     1.76
#>  5        2             2       11610    0.138  11610   0.0111   0.865    -0.270     1.90
#>  6        2             3        3553    0.159   3553   0.0141   0.941    -0.351     1.82
#>  7        3             1       69106    0.144  69106   0.127    0.803     0.655     1.03
#>  8        3             2       51189    0.158  51189   0.104    0.811     0.612     1.02
#>  9        3             3       85055    0.162  85055   0.132    0.625     0.630     1.13
#> 10        4             1       32118    0.0729 32118   0.654    0.100    -0.401     2.15
#> 11        4             2       90837    0.0893 90837   0.643    0.0602   -0.366     2.04
#> 12        4             3       62212    0.140  62212   0.622    0.108    -0.342     2.02
#> 13        5             1       37812    0.288  37812   0.927    0.796     2.99      2.48
#> 14        5             2       47484    0.402  47484   0.909    0.636     3.25      2.39
#> 15        5             3       45008    0.472  45008   0.660    0.570     3.10      2.37
#> # ℹ 2 more variables: feature5 <dbl>, feature6 <dbl>
```



``` r
# some other matches to our specific case

matched_controls  %>%
  filter(.case_id == 1) %>% 
  filter(.control_id != 1)  %>%
  glimpse()
#> Rows: 2
#> Columns: 11
#> $ .case_id      <int> 1, 1
#> $ .match_number <int> 2, 3
#> $ .control_id   <int> 8240, 68691
#> $ .distance     <dbl> 32.25417, 33.19806
#> $ id            <int> 8240, 68691
#> $ feature1      <dbl> 0.9215165, 0.7366597
#> $ feature2      <dbl> 0.1507923, 0.6660830
#> $ feature3      <dbl> -0.5081514, 1.4360348
#> $ feature4      <dbl> 2.582505, 2.880673
#> $ feature5      <dbl> 0.5266785, 0.8102024
#> $ feature6      <dbl> 10, 9
```

