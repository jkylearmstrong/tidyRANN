
<!-- README.md is generated from README.Rmd. Please edit that file -->

# tidyRANN

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![CRAN
status](https://www.r-pkg.org/badges/version/tidyRANN)](https://CRAN.R-project.org/package=tidyRANN)
<!-- badges: end -->

The goal of tidyRANN is to …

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
#> Called from: nn2_tibble(case_data, control_data, num_neighbors = 3, features = c("feature1", 
#>     "feature2", "feature3", "feature4", "feature5", "feature6"), 
#>     )
#> debug: n_cases <- nrow(case)
#> debug: n_controls <- nrow(control)
#> debug: all_data <- bind_rows(case, control)
#> debug: all_data.features <- all_data %>% select(all_of(features))
#> debug: all_data.M <- model.matrix(~., data = all_data.features)[, -1]
#> debug: case_data.M <- all_data.M[1:n_cases, ]
#> debug: control_data.M <- all_data.M[(n_cases + 1):(n_cases + n_controls), 
#>     ]
#> debug: rr_nn2 <- RANN::nn2(data = control_data.M, query = case_data.M, 
#>     k = num_neighbors, ...)
#> debug: nn.idx <- rr_nn2$nn.idx
#> debug: nn_idx_tibble <- as_tibble(nn.idx, .name_repair = "universal", 
#>     rownames = ".case_id") %>% rename_with(~stringr::str_replace(.x, 
#>     "...", "nn_"), ) %>% rename(.case_id = nn_se_id) %>% tidyr::pivot_longer(cols = -.case_id, 
#>     names_to = ".nn", values_to = ".control_id")
#> New names:
#> • `` -> `...1`
#> • `` -> `...2`
#> • `` -> `...3`
#> debug: nn.dists <- rr_nn2$nn.dists
#> debug: nn_dists_tibble <- as_tibble(nn.dists, .name_repair = "universal", 
#>     rownames = ".case_id") %>% rename_with(~stringr::str_replace(.x, 
#>     "...", "nn_"), ) %>% rename(.case_id = nn_se_id) %>% tidyr::pivot_longer(cols = -.case_id, 
#>     names_to = ".nn", values_to = ".distance")
#> New names:
#> • `` -> `...1`
#> • `` -> `...2`
#> • `` -> `...3`
#> debug: RANN_results <- nn_idx_tibble %>% full_join(nn_dists_tibble, 
#>     by = c(".case_id", ".nn")) %>% mutate(.case_id = as.integer(.case_id)) %>% 
#>     rename(.match_number = .nn) %>% mutate(.match_number = as.integer(stringr::str_remove(.match_number, 
#>     "nn_")), )
#> debug: matched_controls <- RANN_results %>% left_join(control %>% mutate(.control_id = row_number()), 
#>     by = c(.control_id = ".control_id"))
#> debug: return(matched_controls)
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
#> # A tibble: 18 × 11
#>    .case_id .match_number .control_id .distance     id feature1 feature2
#>       <int>         <int>       <int>     <dbl>  <int>    <dbl>    <dbl>
#>  1        1             1           1    0           1   0         1    
#>  2        1             2      691262   30.3    691262   0.339     0.770
#>  3        1             3       76433   30.4     76433   0.867     0.274
#>  4        2             1      521323    0.0907 521323   0.296     0.617
#>  5        2             2      685127    0.0918 685127   0.311     0.456
#>  6        2             3      722306    0.104  722306   0.240     0.473
#>  7        3             1      511109    0.119  511109   0.0576    0.815
#>  8        3             2       41579    0.122   41579   0.0281    0.753
#>  9        3             3      772677    0.122  772677   0.106     0.674
#> 10        4             1      284357    0.0811 284357   0.877     0.301
#> 11        4             2      960066    0.0813 960066   0.847     0.335
#> 12        4             3      421436    0.0875 421436   0.840     0.315
#> 13        5             1      155889    0.0386 155889   0.833     0.186
#> 14        5             2      464438    0.0865 464438   0.865     0.166
#> 15        5             3        1317    0.0866   1317   0.906     0.221
#> 16        6             1      962767    0.0552 962767   0.570     0.666
#> 17        6             2      357474    0.0567 357474   0.615     0.658
#> 18        6             3      525708    0.0859 525708   0.657     0.663
#> # ℹ 4 more variables: feature3 <dbl>, feature4 <dbl>, feature5 <dbl>,
#> #   feature6 <dbl>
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
#> $ .control_id   <int> 691262, 76433
#> $ .distance     <dbl> 30.30125, 30.43783
#> $ id            <int> 691262, 76433
#> $ feature1      <dbl> 0.3393778, 0.8669929
#> $ feature2      <dbl> 0.770241, 0.273940
#> $ feature3      <dbl> 0.1178485, -0.3907810
#> $ feature4      <dbl> 2.061757, 1.346799
#> $ feature5      <dbl> 0.9276151, 0.6046106
#> $ feature6      <dbl> 12, 12
```

``` r
the_number_s <- tibble(
  numer = c(0,0,0,0),
  denom = c(0,0,0,0),
  ratio = c(sqrt(2), exp(1), pi, (1 + sqrt(5))/2 ),
  rational = c(0,0,0,0),
  label = c("sqrt(2)", "exp(1)", "pi", "(1 + sqrt(5))/2")
  )
```

``` r
k <- 4

numer <- (10^(k-1)):(10^k)
denom <- (10^((k-1)-1)):(10^(k-1))
search <- expand.grid(numer=numer, denom=numer)

w <- k

w <- w-1

while(w > 0){
  numer_w <- (10^(w-1)):(10^w)
  denom_w <- (10^((w-1)-1)):(10^(w-1))
  search_w <- expand.grid(numer=numer_w, denom=denom_w)
  
  search <- search |>
    dplyr::bind_rows(search_w)
  
  w <- w -1
}
```

``` r
Rational_Search <- search |>
  dplyr::mutate(ratio = numer/denom) |>
  mutate(rational = 0)
```

``` r
matched_rationals <- nn2_tibble(
  the_number_s, Rational_Search,
  num_neighbors = 4,
  features = c("ratio", 'rational'),
  debug=TRUE
)
#> Called from: nn2_tibble(the_number_s, Rational_Search, num_neighbors = 4, 
#>     features = c("ratio", "rational"), debug = TRUE)
#> debug: n_cases <- nrow(case)
#> debug: n_controls <- nrow(control)
#> debug: all_data <- bind_rows(case, control)
#> debug: all_data.features <- all_data %>% select(all_of(features))
#> debug: all_data.M <- model.matrix(~., data = all_data.features)[, -1]
#> debug: case_data.M <- all_data.M[1:n_cases, ]
#> debug: control_data.M <- all_data.M[(n_cases + 1):(n_cases + n_controls), 
#>     ]
#> debug: rr_nn2 <- RANN::nn2(data = control_data.M, query = case_data.M, 
#>     k = num_neighbors, ...)
#> debug: nn.idx <- rr_nn2$nn.idx
#> debug: nn_idx_tibble <- as_tibble(nn.idx, .name_repair = "universal", 
#>     rownames = ".case_id") %>% rename_with(~stringr::str_replace(.x, 
#>     "...", "nn_"), ) %>% rename(.case_id = nn_se_id) %>% tidyr::pivot_longer(cols = -.case_id, 
#>     names_to = ".nn", values_to = ".control_id")
#> New names:
#> • `` -> `...1`
#> • `` -> `...2`
#> • `` -> `...3`
#> • `` -> `...4`
#> debug: nn.dists <- rr_nn2$nn.dists
#> debug: nn_dists_tibble <- as_tibble(nn.dists, .name_repair = "universal", 
#>     rownames = ".case_id") %>% rename_with(~stringr::str_replace(.x, 
#>     "...", "nn_"), ) %>% rename(.case_id = nn_se_id) %>% tidyr::pivot_longer(cols = -.case_id, 
#>     names_to = ".nn", values_to = ".distance")
#> New names:
#> • `` -> `...1`
#> • `` -> `...2`
#> • `` -> `...3`
#> • `` -> `...4`
#> debug: RANN_results <- nn_idx_tibble %>% full_join(nn_dists_tibble, 
#>     by = c(".case_id", ".nn")) %>% mutate(.case_id = as.integer(.case_id)) %>% 
#>     rename(.match_number = .nn) %>% mutate(.match_number = as.integer(stringr::str_remove(.match_number, 
#>     "nn_")), )
#> debug: matched_controls <- RANN_results %>% left_join(control %>% mutate(.control_id = row_number()), 
#>     by = c(.control_id = ".control_id"))
#> debug: return(matched_controls)
```

``` r
matched_rationals |>
  print(n = 12)
#> # A tibble: 16 × 8
#>    .case_id .match_number .control_id    .distance numer denom ratio rational
#>       <int>         <int>       <int>        <dbl> <int> <dbl> <dbl>    <dbl>
#>  1        1             1    42680861 0.0000000107  8119  5741  1.41        0
#>  2        1             2    21273120 0.0000000625  4756  3363  1.41        0
#>  3        1             3    51548239 0.0000000625  9512  6726  1.41        0
#>  4        1             4    33813483 0.0000000625  6726  4756  1.41        0
#>  5        2             1    18036167 0.000000110   8163  3003  2.72        0
#>  6        2             2       10723 0.000000110   2721  1001  2.72        0
#>  7        2             3     9023445 0.000000110   5442  2002  2.72        0
#>  8        2             4    22862160 0.000000172   9620  3539  2.72        0
#>  9        3             1    18469637 0.000000267   9585  3051  3.14        0
#> 10        3             2    12364829 0.000000267   7455  2373  3.14        0
#> 11        3             3     9312425 0.000000267   6390  2034  3.14        0
#> 12        3             4     4225085 0.000000267   4615  1469  3.14        0
#> # ℹ 4 more rows
```
