# Tidy, augment or glance at a nearest neighbor search

These methods follow the conventions of the broom package:

- [`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns one
  row per match.

- [`augment()`](https://generics.r-lib.org/reference/augment.html)
  returns the original rows, with columns that summarize the neighbors
  of each.

- [`glance()`](https://generics.r-lib.org/reference/glance.html) returns
  a single row that describes the whole search.

## Usage

``` r
# S3 method for class 'nn2_fit'
tidy(x, newdata = NULL, ...)

# S3 method for class 'nn2_fit'
augment(x, newdata = NULL, ...)

# S3 method for class 'nn2_fit'
glance(x, ...)
```

## Arguments

- x:

  An object created by
  [`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md).

- newdata:

  A data frame of points to find neighbors for. If `NULL`, the default,
  the neighbors of each row of the stored table are found within that
  table.

- ...:

  Not used.

## Value

A tibble.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) has the
columns `.query_id`, `.neighbor`, `.data_id` and `.distance`, as
described in
[`tidy_nn2()`](https://jkylearmstrong.github.io/tidyRANN/reference/tidy_nn2.md).

[`augment()`](https://generics.r-lib.org/reference/augment.html) has
every row and column of `newdata`, or of the stored table, and:

- `.n_neighbors`: number of neighbors found. In a radius search this can
  be 0, and the columns below are then `NA`.

- `.nearest_id`: row number of the nearest neighbor in the stored table.

- `.nearest_distance`: distance to the nearest neighbor.

- `.mean_distance`: mean distance to the neighbors found.

[`glance()`](https://generics.r-lib.org/reference/glance.html) has the
columns `nobs`, `n_features`, `k`, `radius` (`NA` if not set), `scale`,
`mean_nearest_distance` and `max_nearest_distance`. The last two
summarize the distance from each row of the stored table to its nearest
neighbor, leaving out rows without one.

## Examples

``` r
fit <- nn2_fit(iris, cols = starts_with("Sepal"), k = 3)
new <- data.frame(Sepal.Length = c(5, 6), Sepal.Width = c(3, 3))

tidy(fit, newdata = new)
#> # A tibble: 6 × 4
#>   .query_id .neighbor .data_id .distance
#>       <int>     <int>    <int>     <dbl>
#> 1         1         1       26    0     
#> 2         1         2        2    0.1000
#> 3         1         3       10    0.141 
#> 4         2         1      139    0     
#> 5         2         2       62    0.1000
#> 6         2         3       92    0.1000
augment(fit, newdata = new)
#> # A tibble: 2 × 6
#>   Sepal.Length Sepal.Width .n_neighbors .nearest_id .nearest_distance
#>          <dbl>       <dbl>        <int>       <int>             <dbl>
#> 1            5           3            3          26                 0
#> 2            6           3            3         139                 0
#> # ℹ 1 more variable: .mean_distance <dbl>
glance(fit)
#> # A tibble: 1 × 7
#>    nobs n_features     k radius scale mean_nearest_distance max_nearest_distance
#>   <int>      <int> <int>  <dbl> <lgl>                 <dbl>                <dbl>
#> 1   150          2     3     NA FALSE                0.0839                0.412
```
