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
n_cases <- 5
n_controls <- 1000000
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
#>    .case_id .match_number .control_id .distance     id feature1 feature2 feature3
#>       <int>         <int>       <int>     <dbl>  <int>    <dbl>    <dbl>    <dbl>
#>  1        1             1           1    0           1   0        1         0.5  
#>  2        1             2       18729   29.5     18729   0.186    0.647     0.679
#>  3        1             3      785792   30.4    785792   0.325    0.793    -1.43 
#>  4        2             1      277634    0.111  277634   0.859    0.259     0.421
#>  5        2             2      892561    0.113  892561   0.795    0.299     0.318
#>  6        2             3      557944    0.116  557944   0.765    0.197     0.433
#>  7        3             1      497272    0.111  497272   0.842    0.918     2.12 
#>  8        3             2      403700    0.138  403700   0.972    0.863     2.01 
#>  9        3             3      821681    0.172  821681   0.783    0.951     2.05 
#> 10        4             1      419851    0.116  419851   0.857    0.686     0.925
#> 11        4             2      956906    0.119  956906   0.823    0.653     0.964
#> 12        4             3      687506    0.125  687506   0.808    0.751     0.982
#> 13        5             1      188554    0.0887 188554   0.183    0.0367    0.481
#> 14        5             2      660585    0.0965 660585   0.216    0.0799    0.449
#> 15        5             3      725159    0.107  725159   0.0882   0.164     0.417
#> # ℹ 3 more variables: feature4 <dbl>, feature5 <dbl>, feature6 <dbl>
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
#> $ .control_id   <int> 18729, 785792
#> $ .distance     <dbl> 29.47604, 30.44728
#> $ id            <int> 18729, 785792
#> $ feature1      <dbl> 0.1861921, 0.3245028
#> $ feature2      <dbl> 0.6474076, 0.7933193
#> $ feature3      <dbl> 0.6790079, -1.4305583
#> $ feature4      <dbl> 1.03102, 1.52579
#> $ feature5      <dbl> 0.50395685, 0.02266102
#> $ feature6      <dbl> 13, 12
```

