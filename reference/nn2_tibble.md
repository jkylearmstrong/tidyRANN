# Match cases to their nearest controls

For each row of `case`, find the rows of `control` that are closest to
it, using
[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html).

## Usage

``` r
nn2_tibble(
  case,
  control,
  num_neighbors,
  features,
  ...,
  ties = c("any", "first", "all", "distinct", "error"),
  replace = TRUE,
  .debug = FALSE
)
```

## Arguments

- case:

  A data frame containing the case data.

- control:

  A data frame containing the control data. It must not have columns
  named `.case_id`, `.match_number`, `.control_id` or `.distance`,
  because the result adds them.

- num_neighbors:

  The number of nearest neighbors to find, a whole number.

- features:

  A character vector of feature names to be used for matching. They must
  not contain missing or infinite values. A feature with the same value
  in every row has no effect on the matches.

- ...:

  Additional arguments to be passed to the
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html)
  function.

- ties:

  What to do when controls are tied for the last of the `num_neighbors`
  places. The default, `"any"`, leaves the choice to
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html).
  See
  [`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md)
  for the other options.

- replace:

  If `TRUE`, the default, a control can be matched to several cases. If
  `FALSE`, each control is used at most once, with the closest pairs
  matched first. See
  [`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md)
  for details.

- .debug:

  If `TRUE`, start the
  [`browser()`](https://rdrr.io/r/base/browser.html) at the top of the
  function.

## Value

A `tibble` with one row per match. `.case_id` and `.control_id` are row
numbers in `case` and `control`, `.match_number` ranks the matches of a
case from the nearest, and `.distance` is the distance between the two.
The columns of `control` follow. In a radius search, a case has only as
many rows as there are controls within the radius.

## Details

Factor and character features are expanded with
[`stats::model.matrix()`](https://rdrr.io/r/stats/model.matrix.html), so
two different levels are 1 apart if one of them is the reference level,
and `sqrt(2)` apart otherwise. Levels of an ordered factor are always
`sqrt(2)` apart.
[`nn2_join()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_join.md)
treats all levels alike. It also returns the columns of `case`, and can
standardize the features.

## Examples

``` r
set.seed(1)
case_data <- data.frame(age = c(34, 61), bmi = c(22.5, 30.1))
control_data <- data.frame(
  id = 1:1000,
  age = runif(1000, 18, 90),
  bmi = rnorm(1000, 26, 4)
)

nn2_tibble(
  case_data,
  control_data,
  num_neighbors = 3,
  features = c("age", "bmi")
)
#> # A tibble: 6 × 7
#>   .case_id .match_number .control_id .distance    id   age   bmi
#>      <int>         <int>       <int>     <dbl> <int> <dbl> <dbl>
#> 1        1             1         290     0.352   290  33.9  22.8
#> 2        1             2         860     0.945   860  34.9  22.7
#> 3        1             3         905     1.22    905  34.3  23.7
#> 4        2             1          32     0.601    32  61.2  30.7
#> 5        2             2         694     0.778   694  61.1  30.9
#> 6        2             3         685     1.01    685  61.0  29.1
```
