# tidyRANN

tidyRANN provides tidy wrappers for
[RANN](https://cran.r-project.org/package=RANN), a fast nearest neighbor
search built on the [ANN](https://www.cs.umd.edu/~mount/ANN/) library.
You pass in data frames and get back a tibble with one row per match.

| Function | What it does |
|----|----|
| [`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md) | Finds neighbors between two data frames, or within one |
| [`nn2_join()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_join.md) | Joins two data frames by nearest neighbor |
| [`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md) | Sets up a search for [`tidy()`](https://generics.r-lib.org/reference/tidy.html), [`augment()`](https://generics.r-lib.org/reference/augment.html) and [`glance()`](https://generics.r-lib.org/reference/glance.html) |
| [`match_table()`](https://jkylearmstrong.github.io/tidyRANN/reference/match_table.md), [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) | Show the matches as a table or a plot |
| [`nn2_tibble()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_tibble.md) | Matches cases to their nearest controls |
| [`tidy_nn2()`](https://jkylearmstrong.github.io/tidyRANN/reference/tidy_nn2.md) | Turns the raw output of [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html) into a tibble |

## Installation

You can install the development version of tidyRANN from GitHub:

``` r

# install.packages("pak")
pak::pak("jkylearmstrong/tidyRANN")
```

## Find neighbors

Find the three flowers most similar to each flower in `iris`:

``` r

library(tidyRANN)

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
```

`.query_id` and `.data_id` are row numbers. Set `scale = TRUE` to
standardize the columns first, `radius` to limit how far away a neighbor
can be, or `ties` to choose what happens to duplicated rows and other
ties.

## Join by nearest neighbor

[`nn2_join()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_join.md)
works like a dplyr join, except that rows match when they are close
rather than equal:

``` r

shops <- data.frame(shop = c("A", "B", "C"), east = c(0, 5, 9), north = c(0, 5, 1))
homes <- data.frame(home = 1:3, east = c(1, 6, 30), north = c(1, 4, 30))

nn2_join(homes, shops, by = c("east", "north"), k = 1)
#> # A tibble: 3 × 8
#>    home east.x north.x shop  east.y north.y .neighbor .distance
#>   <int>  <dbl>   <dbl> <chr>  <dbl>   <dbl>     <int>     <dbl>
#> 1     1      1       1 A          0       0         1      1.41
#> 2     2      6       4 B          5       5         1      1.41
#> 3     3     30      30 B          5       5         1     35.4
```

## Use broom verbs

[`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md)
stores a table and the settings of a search.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) then gives
one row per match,
[`augment()`](https://generics.r-lib.org/reference/augment.html) adds a
summary to each original row, and
[`glance()`](https://generics.r-lib.org/reference/glance.html) describes
the whole search in one row:

``` r

fit <- nn2_fit(iris, cols = -Species, k = 3, scale = TRUE)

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

## See the matches

[`match_table()`](https://jkylearmstrong.github.io/tidyRANN/reference/match_table.md)
puts each row next to its neighbors, and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws them:

``` r

library(ggplot2)

new <- data.frame(Sepal.Length = c(5, 6.2), Sepal.Width = c(3, 3.2))
fit <- nn2_fit(iris, cols = starts_with("Sepal"), k = 5)

match_table(fit, newdata = new)
#> # A tibble: 10 × 11
#>    .query_id .neighbor .data_id .distance Sepal.Length_query
#>        <int>     <int>    <int>     <dbl>              <dbl>
#>  1         1         1       26    0                     5  
#>  2         1         2        2    0.1000                5  
#>  3         1         3       10    0.141                 5  
#>  4         1         4       35    0.141                 5  
#>  5         1         5       13    0.200                 5  
#>  6         2         1       57    0.141                 6.2
#>  7         2         2      101    0.141                 6.2
#>  8         2         3      149    0.200                 6.2
#>  9         2         4       52    0.200                 6.2
#> 10         2         5      116    0.200                 6.2
#> # ℹ 6 more variables: Sepal.Length_neighbor <dbl>, Sepal.Width_query <dbl>,
#> #   Sepal.Width_neighbor <dbl>, Petal.Length_neighbor <dbl>,
#> #   Petal.Width_neighbor <dbl>, Species_neighbor <fct>
autoplot(fit, newdata = new)
```

![Scatter plot of sepal length and width. Lines join two new flowers to
their five nearest neighbors.](reference/figures/README-plot-1.png)

## Match cases to controls

``` r

cases <- data.frame(age = c(34, 61), bmi = c(22.5, 30.1))
controls <- data.frame(
  id = 1:100000,
  age = runif(100000, 18, 90),
  bmi = rnorm(100000, 26, 4)
)

nn2_tibble(cases, controls, num_neighbors = 3, features = c("age", "bmi"))
#> # A tibble: 6 × 7
#>   .case_id .match_number .control_id .distance    id   age   bmi
#>      <int>         <int>       <int>     <dbl> <int> <dbl> <dbl>
#> 1        1             1       81773    0.0141 81773  34.0  22.5
#> 2        1             2       14779    0.0802 14779  34.1  22.5
#> 3        1             3       67043    0.1000 67043  33.9  22.4
#> 4        2             1       91499    0.0176 91499  61.0  30.1
#> 5        2             2       93776    0.0539 93776  61.0  30.2
#> 6        2             3       23855    0.0617 23855  60.9  30.1
```

Set `replace = FALSE` to use each control at most once.

See
[`vignette("tidyRANN")`](https://jkylearmstrong.github.io/tidyRANN/articles/tidyRANN.md)
for more, and
[`vignette("choosing-settings")`](https://jkylearmstrong.github.io/tidyRANN/articles/choosing-settings.md)
for help with scaling, `k`, `radius`, ties and replacement.
[`vignette("case-control")`](https://jkylearmstrong.github.io/tidyRANN/articles/case-control.md)
works through a matched case-control study.

## Code of conduct

Please note that the tidyRANN project is released with a [Contributor
Code of
Conduct](https://github.com/jkylearmstrong/tidyRANN/blob/main/.github/CODE_OF_CONDUCT.md).
By contributing to this project, you agree to abide by its terms.
