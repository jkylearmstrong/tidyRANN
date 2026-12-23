# Set up a nearest neighbor search for use with broom-style verbs

`nn2_fit()` stores a table together with the settings of a search. Use
[tidy()](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit-methods.md),
[augment()](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit-methods.md)
and
[glance()](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit-methods.md)
on the result, as you would with a model and the broom package.

## Usage

``` r
nn2_fit(
  data,
  cols = dplyr::everything(),
  k = NULL,
  radius = NULL,
  scale = FALSE,
  ties = c("first", "all", "distinct", "error", "any"),
  replace = TRUE,
  exclude_self = TRUE,
  ...
)
```

## Arguments

- data:

  A data frame of points to search in.

- cols:

  \<[`tidy-select`](https://dplyr.tidyverse.org/reference/dplyr_tidy_select.html)\>
  Columns of `data` to measure distance on. They must also exist in
  `query`. Defaults to all columns.

- k:

  Number of neighbors to find for each query row. Defaults to 10, or to
  every available row if there are fewer.

- radius:

  If supplied, only return neighbors within this distance. `k` still
  applies, so a query row can have fewer than `k` matches, or none. With
  `scale = TRUE`, the radius is in standardized units.

- scale:

  If `TRUE`, standardize each numeric column by the mean and standard
  deviation it has in `data`. Factor and character columns are left
  alone.

- ties:

  What to do when rows are tied for the last of the `k` places:
  `"first"` (the default), `"all"`, `"distinct"`, `"error"` or `"any"`.
  See the section on ties.

- replace:

  If `TRUE`, the default, a row can be the neighbor of several query
  rows. If `FALSE`, each row is used at most once. See the section on
  replacement.

- exclude_self:

  If `TRUE`, a row of `data` is not returned as its own neighbor. This
  does not apply to searches with `newdata`.

- ...:

  Other arguments passed to
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html):
  `treetype`, `searchtype` and `eps`.

## Value

An object of class `nn2_fit`.

## Details

Nothing is searched until you call one of those verbs, and each call
runs its own search.

## How distance is measured

Distances are Euclidean. Numeric and logical columns are used as they
are, so columns with a large range dominate unless you set
`scale = TRUE`. A factor or character column adds 0 to the squared
distance when the levels agree, and 1 when they differ. Missing and
infinite values are an error.

## Ties

Several rows can be equally far from a query, most often because they
are identical in the columns compared. When they do not all fit within
`k`, `ties` decides what happens:

- `"first"` keeps the rows that come first in the table, so there are
  never more than `k` neighbors.

- `"all"` keeps every row tied for the last place, so there can be more
  than `k` neighbors, as with `with_ties = TRUE` in
  [`dplyr::slice_min()`](https://dplyr.tidyverse.org/reference/slice.html).

- `"distinct"` counts identical rows as one neighbor and returns the
  first of them, so copies do not use up `k`. Ties between rows that
  differ go to the first.

- `"error"` stops, so that you can decide.

- `"any"` leaves the choice to
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html).
  It is the fastest, but which of the tied rows you get is arbitrary.

Tied neighbors are ranked in row order, except with `"any"`. Distances
only count as tied if they are exactly equal, and with `eps > 0` some
ties can be missed.

## Replacement

With `replace = FALSE`, each row of the searched table is matched at
most once. The closest pair is matched first, then the next closest
among the rows that are left, and so on. Every query gets its first
neighbor before any gets a second. Exact ties go to the query that comes
first, and then to the first row.

This is greedy matching. It does not minimize the total distance, and a
query can end up with a neighbor that is far away, or with none once the
rows run out. Set `radius` to rule out poor matches. `ties` must be
`"first"` or `"any"`, which then do the same.

## Examples

``` r
fit <- nn2_fit(iris, cols = -Species, k = 3, scale = TRUE)
fit
#> <nn2_fit> nearest neighbor search
#> Rows:    150
#> Columns: Sepal.Length, Sepal.Width, Petal.Length, Petal.Width
#> k:       3
#> Scaled:  yes

tidy(fit)
#> # A tibble: 450 × 4
#>    .query_id .neighbor .data_id .distance
#>        <int>     <int>    <int>     <dbl>
#>  1         1         1       18     0.131
#>  2         1         2       28     0.133
#>  3         1         3       41     0.187
#>  4         2         1       26     0.166
#>  5         2         2       13     0.178
#>  6         2         3       46     0.178
#>  7         3         1       48     0.133
#>  8         3         2       30     0.170
#>  9         3         3        4     0.283
#> 10         4         1       48     0.236
#> # ℹ 440 more rows
augment(fit)
#> # A tibble: 150 × 9
#>    Sepal.Length Sepal.Width Petal.Length Petal.Width Species .n_neighbors
#>           <dbl>       <dbl>        <dbl>       <dbl> <fct>          <int>
#>  1          5.1         3.5          1.4         0.2 setosa             3
#>  2          4.9         3            1.4         0.2 setosa             3
#>  3          4.7         3.2          1.3         0.2 setosa             3
#>  4          4.6         3.1          1.5         0.2 setosa             3
#>  5          5           3.6          1.4         0.2 setosa             3
#>  6          5.4         3.9          1.7         0.4 setosa             3
#>  7          4.6         3.4          1.4         0.3 setosa             3
#>  8          5           3.4          1.5         0.2 setosa             3
#>  9          4.4         2.9          1.4         0.2 setosa             3
#> 10          4.9         3.1          1.5         0.1 setosa             3
#> # ℹ 140 more rows
#> # ℹ 3 more variables: .nearest_id <int>, .nearest_distance <dbl>,
#> #   .mean_distance <dbl>
glance(fit)
#> # A tibble: 1 × 7
#>    nobs n_features     k radius scale mean_nearest_distance max_nearest_distance
#>   <int>      <int> <int>  <dbl> <lgl>                 <dbl>                <dbl>
#> 1   150          4     3     NA TRUE                  0.307                 1.39
```
