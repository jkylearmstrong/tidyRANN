# Find nearest neighbors between data frames

For every row of `query`, find the nearest rows of `data` using
[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html),
and return the matches as a tibble with one row per query-neighbor pair.

## Usage

``` r
nn2_neighbors(
  data,
  query = NULL,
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

- query:

  A data frame of points to find neighbors for. If `NULL`, the default,
  the neighbors of each row of `data` are found within `data`.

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

  If `TRUE`, a row is not returned as its own neighbor. This only
  applies when `query` is `NULL`.

- ...:

  Other arguments passed to
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html):
  `treetype`, `searchtype` and `eps`.

## Value

A tibble with columns `.query_id`, `.neighbor`, `.data_id` and
`.distance`, as described in
[`tidy_nn2()`](https://jkylearmstrong.github.io/tidyRANN/reference/tidy_nn2.md).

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

## See also

[`nn2_join()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_join.md)
to get the matched rows themselves.

## Examples

``` r
# Neighbors of each flower among the other flowers
nn2_neighbors(iris, cols = -Species, k = 3)
#> # A tibble: 450 × 4
#>    .query_id .neighbor .data_id .distance
#>        <int>     <int>    <int>     <dbl>
#>  1         1         1       18     0.1  
#>  2         1         2        5     0.141
#>  3         1         3       40     0.141
#>  4         2         1       35     0.141
#>  5         2         2       46     0.141
#>  6         2         3       13     0.141
#>  7         3         1       48     0.141
#>  8         3         2        4     0.245
#>  9         3         3        7     0.265
#> 10         4         1       48     0.141
#> # ℹ 440 more rows

# Neighbors of new points
new <- data.frame(Sepal.Length = c(5, 6), Sepal.Width = c(3, 3))
nn2_neighbors(iris, new, cols = starts_with("Sepal"), k = 2)
#> # A tibble: 4 × 4
#>   .query_id .neighbor .data_id .distance
#>       <int>     <int>    <int>     <dbl>
#> 1         1         1       26    0     
#> 2         1         2        2    0.1000
#> 3         2         1      139    0     
#> 4         2         2       62    0.1000

# Everything within a radius
nn2_neighbors(iris, new, cols = starts_with("Sepal"), k = 150, radius = 0.15)
#> # A tibble: 11 × 4
#>    .query_id .neighbor .data_id .distance
#>        <int>     <int>    <int>     <dbl>
#>  1         1         1       26    0     
#>  2         1         2        2    0.1000
#>  3         1         3       10    0.141 
#>  4         1         4       35    0.141 
#>  5         2         1      139    0     
#>  6         2         2       62    0.1000
#>  7         2         3       92    0.1000
#>  8         2         4      128    0.1000
#>  9         2         5      150    0.1000
#> 10         2         6       79    0.100 
#> 11         2         7       64    0.141 
```
