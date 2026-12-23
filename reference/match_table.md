# See each query next to its neighbors

`match_table()` runs the search set up by
[`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md)
and lays out the values of each query row together with those of its
neighbors, so that you can judge the matches by eye.

## Usage

``` r
match_table(x, newdata = NULL, layout = c("wide", "long"))
```

## Arguments

- x:

  An object created by
  [`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md).

- newdata:

  A data frame of points to find neighbors for. If `NULL`, the default,
  the neighbors of each row of the stored table are found within that
  table.

- layout:

  How to lay out the table:

  - `"wide"`, the default, has one row per match, with the two values of
    each column next to each other.

  - `"long"` has one row for each query, followed by one row for each of
    its neighbors.

## Value

A tibble. The columns that were compared come first, followed by any
others. Queries without a neighbor are included, so you can see which
ones they are.

With `layout = "wide"`, it has the columns `.query_id`, `.neighbor`,
`.data_id` and `.distance`, and then a pair of columns that end in
`_query` and `_neighbor` for each column of the data.

With `layout = "long"`, it has the columns `.query_id`, `.role`
(`"query"` or `"neighbor"`), `.neighbor` (0 for the query), `.row_id`
(row number in the table that the row comes from) and `.distance`, and
then the columns of the data. Columns whose type differs between the
tables become character. The data must not already have columns with the
names listed here.

## See also

[autoplot()](https://jkylearmstrong.github.io/tidyRANN/reference/autoplot.nn2_fit.md)
to plot the matches.

## Examples

``` r
cases <- data.frame(age = c(34, 61), bmi = c(22.5, 30.1))
controls <- data.frame(
  id = 1:5,
  age = c(30, 36, 60, 65, 70),
  bmi = c(23, 22, 31, 29, 25)
)
fit <- nn2_fit(controls, cols = c(age, bmi), k = 2)

match_table(fit, newdata = cases)
#> # A tibble: 4 × 9
#>   .query_id .neighbor .data_id .distance age_query age_neighbor bmi_query
#>       <int>     <int>    <int>     <dbl>     <dbl>        <dbl>     <dbl>
#> 1         1         1        2      2.06        34           36      22.5
#> 2         1         2        1      4.03        34           30      22.5
#> 3         2         1        3      1.35        61           60      30.1
#> 4         2         2        4      4.15        61           65      30.1
#> # ℹ 2 more variables: bmi_neighbor <dbl>, id_neighbor <int>
match_table(fit, newdata = cases, layout = "long")
#> # A tibble: 6 × 8
#>   .query_id .role    .neighbor .row_id .distance   age   bmi    id
#>       <int> <chr>        <int>   <int>     <dbl> <dbl> <dbl> <int>
#> 1         1 query            0       1     NA       34  22.5    NA
#> 2         1 neighbor         1       2      2.06    36  22       2
#> 3         1 neighbor         2       1      4.03    30  23       1
#> 4         2 query            0       2     NA       61  30.1    NA
#> 5         2 neighbor         1       3      1.35    60  31       3
#> 6         2 neighbor         2       4      4.15    65  29       4
```
