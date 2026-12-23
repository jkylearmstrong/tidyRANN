# Choosing settings

``` r

library(tidyRANN)
library(dplyr)
```

This guide goes through the choices that change which neighbors you get.
The examples match three cases to a pool of controls:

``` r

cases <- data.frame(age = c(34, 61, 63), bmi = c(22.5, 30.1, 29.5))
controls <- data.frame(
  age = round(runif(200, 18, 90)),
  bmi = round(rnorm(200, 26, 4), 1)
)
```

| Question                              | Setting                         |
|---------------------------------------|---------------------------------|
| Are the columns in different units?   | `scale = TRUE`                  |
| How many neighbors do I need?         | `k`                             |
| Is there a distance that is too far?  | `radius`                        |
| May a row be used more than once?     | `replace`                       |
| What if several rows are equally far? | `ties`                          |
| Should a row be its own neighbor?     | `exclude_self`                  |
| Is the search too slow?               | `eps`, `treetype`, `searchtype` |

## Are the columns in different units?

A difference of 1 counts the same in every column. That is right for
coordinates, but not for years of age and BMI. `scale = TRUE` divides
each numeric column by its standard deviation in the searched table, so
that a typical difference counts the same in each.

Use it unless the columns share a unit. Factor and character columns add
1 to the squared distance when they differ, which weighs as much as one
standard deviation when the other columns are scaled.

## How many neighbors, and how far?

Plot how the distance grows with each further neighbor:

``` r

library(ggplot2)

fit <- nn2_fit(controls, k = 8, scale = TRUE)
autoplot(fit, type = "distance")
```

![Box plots of distance for the first to the eighth neighbor. Distances
grow
steadily.](choosing-settings_files/figure-html/unnamed-chunk-3-1.png)

A small `k` keeps the matches close. A larger `k` averages over more
rows, but the later ones are less alike. `radius` drops neighbors beyond
a distance you choose, so poor matches are left out and not hidden. With
`scale = TRUE` it is in standard deviations.

With a `radius`, `k` still limits the number of neighbors. To get all of
them, set `k` to the number of rows in the table.

## May a row be used more than once?

With `replace = TRUE`, the default, the same control can be matched to
several cases. Every case gets its closest controls:

``` r

nn2_join(cases, controls, by = c("age", "bmi"), k = 2, scale = TRUE)
#> # A tibble: 6 × 6
#>   age.x bmi.x age.y bmi.y .neighbor .distance
#>   <dbl> <dbl> <dbl> <dbl>     <int>     <dbl>
#> 1    34  22.5    32  23           1    0.161 
#> 2    34  22.5    32  23.2         2    0.206 
#> 3    61  30.1    61  29.8         1    0.0780
#> 4    61  30.1    58  29.9         2    0.152 
#> 5    63  29.5    61  29.8         1    0.123 
#> 6    63  29.5    58  29.9         2    0.260
```

With `replace = FALSE`, each control is used at most once. The closest
pairs are matched first, and a case whose control is taken gets its next
nearest:

``` r

nn2_join(
  cases,
  controls,
  by = c("age", "bmi"),
  k = 2,
  scale = TRUE,
  replace = FALSE
)
#> # A tibble: 6 × 6
#>   age.x bmi.x age.y bmi.y .neighbor .distance
#>   <dbl> <dbl> <dbl> <dbl>     <int>     <dbl>
#> 1    34  22.5    32  23           1    0.161 
#> 2    34  22.5    32  23.2         2    0.206 
#> 3    61  30.1    61  29.8         1    0.0780
#> 4    61  30.1    67  30.5         2    0.304 
#> 5    63  29.5    58  29.9         1    0.260 
#> 6    63  29.5    71  30.3         2    0.434
```

- Allow reuse when you want the closest matches, or have few controls.
  If you analyze the matched rows afterwards, take into account that
  some appear more than once.
- Forbid reuse when each control may only count once, and there are
  plenty of them. Some matches will be further apart, so set a `radius`
  to rule out bad ones.

To see how often each row is used, count the row numbers:

``` r

nn2_neighbors(controls, cases, k = 5, scale = TRUE) |>
  count(.data_id, sort = TRUE) |>
  head(3)
#> # A tibble: 3 × 2
#>   .data_id     n
#>      <int> <int>
#> 1       34     2
#> 2      132     2
#> 3      155     2
```

Matching without replacement is greedy. It does not make the total
distance as small as possible, which is known as optimal matching. The
MatchIt and optmatch packages offer that, along with tools to estimate
effects after matching.

## What if several rows are equally far?

This is common with whole numbers and categories.

| `ties`       | Use it when                                                  |
|--------------|--------------------------------------------------------------|
| `"first"`    | you need exactly `k`, and row order is as good a rule as any |
| `"all"`      | leaving out an equally good row would be unfair              |
| `"distinct"` | copies of a row carry no extra information                   |
| `"error"`    | you want to know that it happened                            |
| `"any"`      | you don’t care which row you get                             |

If row order means something, such as the date of enrollment, `"first"`
favors the early rows. Shuffle the table first to avoid that.

## Should a row be its own neighbor?

When you search a table against itself, each row is left out of its own
neighbors. Set `exclude_self = FALSE` to include it, for example to
compare with the output of
[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html).
If you pass the same table as `query`, it is treated as a separate
table, and nothing is left out.

## Is the search too slow?

The defaults are exact and suit most tables. With `eps = 0.1`, a
neighbor can be up to 10% further away than the true one, in return for
speed. `treetype` and `searchtype` do not change exact results. Tree
searches slow down as you compare more columns, so leaving out columns
that do not matter helps both the speed and the matches.

## Check the matches

Always look at the matches before you use them.
[`match_table()`](https://jkylearmstrong.github.io/tidyRANN/reference/match_table.md)
puts each case next to its controls:

``` r

fit <- nn2_fit(controls, k = 2, scale = TRUE, replace = FALSE)
match_table(fit, newdata = cases)
#> # A tibble: 6 × 8
#>   .query_id .neighbor .data_id .distance age_query age_neighbor bmi_query
#>       <int>     <int>    <int>     <dbl>     <dbl>        <dbl>     <dbl>
#> 1         1         1      157    0.161         34           32      22.5
#> 2         1         2      191    0.206         34           32      22.5
#> 3         2         1      132    0.0780        61           61      30.1
#> 4         2         2       34    0.304         61           67      30.1
#> 5         3         1      162    0.260         63           58      29.5
#> 6         3         2       96    0.434         63           71      29.5
#> # ℹ 1 more variable: bmi_neighbor <dbl>
```

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws them, with a line from each case to its matches:

``` r

autoplot(fit, newdata = cases)
```

![Scatter plot of age and BMI. Lines join three cases to two controls
each.](choosing-settings_files/figure-html/unnamed-chunk-8-1.png)

[`augment()`](https://generics.r-lib.org/reference/augment.html) helps
to find cases that were not matched well:

``` r

augment(fit, newdata = cases) |>
  arrange(desc(.nearest_distance))
#> # A tibble: 3 × 6
#>     age   bmi .n_neighbors .nearest_id .nearest_distance .mean_distance
#>   <dbl> <dbl>        <int>       <int>             <dbl>          <dbl>
#> 1    63  29.5            2         162            0.260           0.347
#> 2    34  22.5            2         157            0.161           0.183
#> 3    61  30.1            2         132            0.0780          0.191
```
