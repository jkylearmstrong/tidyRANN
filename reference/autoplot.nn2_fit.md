# Plot the matches of a nearest neighbor search

This needs the ggplot2 package. It runs the search set up by
[`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md)
and returns a ggplot object, so you can add your own scales, labels and
themes.

## Usage

``` r
# S3 method for class 'nn2_fit'
autoplot(
  object,
  newdata = NULL,
  type = c("matches", "distance"),
  vars = NULL,
  background = TRUE,
  ...
)
```

## Arguments

- object:

  An object created by
  [`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md).

- newdata:

  A data frame of points to find neighbors for. If `NULL`, the default,
  the neighbors of each row of the stored table are found within that
  table.

- type:

  What to plot:

  - `"matches"`, the default, plots two columns against each other and
    joins each query to its neighbors with a line.

  - `"distance"` shows how the distance grows from the first neighbor to
    the last, which helps to choose `k` and `radius`.

- vars:

  Names of the two columns to plot when `type = "matches"`. Defaults to
  the first two numeric columns that were compared. If more columns were
  compared, rows can look closer or further apart than they are.

- background:

  If `TRUE`, also show the rows that were not matched when
  `type = "matches"`. Turn this off if the table is very large.

- ...:

  Not used.

## Value

A ggplot object.

## See also

[`match_table()`](https://jkylearmstrong.github.io/tidyRANN/reference/match_table.md)
to see the matches as a table.

## Examples

``` r
library(ggplot2)

new <- data.frame(Sepal.Length = c(5, 6.2), Sepal.Width = c(3, 3.2))
fit <- nn2_fit(iris, cols = starts_with("Sepal"), k = 5)

autoplot(fit, newdata = new)

autoplot(fit, type = "distance")
```
