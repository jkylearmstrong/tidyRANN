# Join two data frames by nearest neighbor

`nn2_join()` works like a dplyr join, except that rows match when they
are close rather than when they are equal. Each row of `x` is joined to
its `k` nearest rows of `y`.

## Usage

``` r
nn2_join(
  x,
  y,
  by,
  k = 1,
  radius = NULL,
  type = c("inner", "left"),
  scale = FALSE,
  ties = c("first", "all", "distinct", "error", "any"),
  replace = TRUE,
  suffix = c(".x", ".y"),
  ...
)
```

## Arguments

- x, y:

  Data frames. Neighbors are found in `y` for every row of `x`.

- by:

  A character vector of columns to measure distance on. Use a named
  vector when the names differ, so `by = c("a" = "b")` compares `x$a`
  with `y$b`.

- k:

  Number of neighbors to find for each row of `x`.

- radius:

  If supplied, only match rows of `y` within this distance.

- type:

  With `"inner"`, the default, rows of `x` that have no neighbor within
  `radius` are dropped. With `"left"` they are kept, with `NA` in the
  columns that come from `y`. The two are the same when there is no
  `radius`.

- scale:

  If `TRUE`, standardize each numeric column by the mean and standard
  deviation it has in `y`.

- ties:

  What to do when rows are tied for the last of the `k` places:
  `"first"` (the default), `"all"`, `"distinct"`, `"error"` or `"any"`.
  See the section on ties.

- replace:

  If `TRUE`, the default, a row can be the neighbor of several query
  rows. If `FALSE`, each row is used at most once. See the section on
  replacement.

- suffix:

  Suffixes that tell apart columns that appear in both tables.

- ...:

  Other arguments passed to
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html):
  `treetype`, `searchtype` and `eps`.

## Value

A tibble with all columns of `x`, all columns of `y`, and:

- `.neighbor`: rank of the neighbor, where 1 is the nearest.

- `.distance`: distance between the two rows.

Unlike an equality join, the `by` columns of both tables are kept,
because their values usually differ. Any grouping is dropped.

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

[`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md)
to get row numbers instead of joined rows.

## Examples

``` r
shops <- data.frame(
  shop = c("A", "B", "C"),
  east = c(0, 5, 9),
  north = c(0, 5, 1)
)
homes <- data.frame(home = 1:3, east = c(1, 6, 30), north = c(1, 4, 30))

# The nearest shop to each home
nn2_join(homes, shops, by = c("east", "north"), k = 1)
#> # A tibble: 3 × 8
#>    home east.x north.x shop  east.y north.y .neighbor .distance
#>   <int>  <dbl>   <dbl> <chr>  <dbl>   <dbl>     <int>     <dbl>
#> 1     1      1       1 A          0       0         1      1.41
#> 2     2      6       4 B          5       5         1      1.41
#> 3     3     30      30 B          5       5         1     35.4 

# Only shops within 5 units, keeping homes that have none
nn2_join(
  homes,
  shops,
  by = c("east", "north"),
  k = 3,
  radius = 5,
  type = "left"
)
#> # A tibble: 4 × 8
#>    home east.x north.x shop  east.y north.y .neighbor .distance
#>   <int>  <dbl>   <dbl> <chr>  <dbl>   <dbl>     <int>     <dbl>
#> 1     1      1       1 A          0       0         1      1.41
#> 2     2      6       4 B          5       5         1      1.41
#> 3     2      6       4 C          9       1         2      4.24
#> 4     3     30      30 NA        NA      NA        NA     NA   
```
