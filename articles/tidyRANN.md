# Nearest neighbors with tidyRANN

``` r

library(tidyRANN)
library(dplyr)
```

## From matrices to a tibble

[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html)
returns two matrices, one of row numbers and one of distances.
[`tidy_nn2()`](https://jkylearmstrong.github.io/tidyRANN/reference/tidy_nn2.md)
combines them, with one row per match:

``` r

raw <- RANN::nn2(as.matrix(iris[1:4]), k = 3)
str(raw)
#> List of 2
#>  $ nn.idx  : int [1:150, 1:3] 1 2 3 4 5 6 7 8 9 10 ...
#>  $ nn.dists: num [1:150, 1:3] 0 0 0 0 0 0 0 0 0 0 ...
tidy_nn2(raw)
#> # A tibble: 450 × 4
#>    .query_id .neighbor .data_id .distance
#>        <int>     <int>    <int>     <dbl>
#>  1         1         1        1     0    
#>  2         1         2       18     0.1  
#>  3         1         3        5     0.141
#>  4         2         1        2     0    
#>  5         2         2       35     0.141
#>  6         2         3       46     0.141
#>  7         3         1        3     0    
#>  8         3         2       48     0.141
#>  9         3         3        4     0.245
#> 10         4         1        4     0    
#> # ℹ 440 more rows
```

Every flower is its own nearest neighbor here, because
[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html)
searches the same table it takes the queries from.
[`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md)
leaves those matches out, unless you set `exclude_self = FALSE`:

``` r

nn2_neighbors(iris, cols = -Species, k = 2)
#> # A tibble: 300 × 4
#>    .query_id .neighbor .data_id .distance
#>        <int>     <int>    <int>     <dbl>
#>  1         1         1       18     0.1  
#>  2         1         2        5     0.141
#>  3         2         1       35     0.141
#>  4         2         2       46     0.141
#>  5         3         1       48     0.141
#>  6         3         2        4     0.245
#>  7         4         1       48     0.141
#>  8         4         2       30     0.173
#>  9         5         1       38     0.141
#> 10         5         2        1     0.141
#> # ℹ 290 more rows
```

The result is an ordinary tibble, so dplyr does the rest. For example,
the mean distance to the five nearest neighbors is a simple outlier
score:

``` r

nn2_neighbors(iris, cols = -Species, k = 5) |>
  summarise(score = mean(.distance), .by = .query_id) |>
  slice_max(score, n = 3)
#> # A tibble: 3 × 2
#>   .query_id score
#>       <int> <dbl>
#> 1       132 0.836
#> 2       118 0.823
#> 3       107 0.810
```

## Columns on different scales

Distances are Euclidean, so a column with a large range dominates.
Without scaling, the 25-year-old in row 1 is matched to the 70-year-old
in row 2, because their incomes are 100 apart. With `scale = TRUE`, the
match is the 27-year-old in row 3:

``` r

people <- data.frame(
  age = c(25, 70, 27, 45),
  income = c(50000, 50100, 50900, 80000)
)

nn2_neighbors(people, k = 1)
#> # A tibble: 4 × 4
#>   .query_id .neighbor .data_id .distance
#>       <int>     <int>    <int>     <dbl>
#> 1         1         1        2      110.
#> 2         2         1        1      110.
#> 3         3         1        2      801.
#> 4         4         1        3    29100.
nn2_neighbors(people, k = 1, scale = TRUE)
#> # A tibble: 4 × 4
#>   .query_id .neighbor .data_id .distance
#>       <int>     <int>    <int>     <dbl>
#> 1         1         1        3     0.113
#> 2         2         1        3     2.06 
#> 3         3         1        1     0.113
#> 4         4         1        3     2.14
```

`scale = TRUE` uses the mean and standard deviation of the table being
searched.

## Searching within a radius

With `radius`, neighbors further away are left out. `k` is still the
most you get for each row. `type = "left"` keeps the rows that have no
match:

``` r

shops <- data.frame(
  shop = c("A", "B", "C"),
  east = c(0, 5, 9),
  north = c(0, 5, 1)
)
homes <- data.frame(home = 1:3, east = c(1, 6, 30), north = c(1, 4, 30))

nn2_join(
  homes,
  shops,
  by = c("east", "north"),
  k = 3,
  radius = 7,
  type = "left"
)
#> # A tibble: 5 × 8
#>    home east.x north.x shop  east.y north.y .neighbor .distance
#>   <int>  <dbl>   <dbl> <chr>  <dbl>   <dbl>     <int>     <dbl>
#> 1     1      1       1 A          0       0         1      1.41
#> 2     1      1       1 B          5       5         2      5.66
#> 3     2      6       4 B          5       5         1      1.41
#> 4     2      6       4 C          9       1         2      4.24
#> 5     3     30      30 NA        NA      NA        NA     NA
```

## Duplicates and ties

Rows can be equally far from a query, most often because they are
identical. `ties` says what to do when they do not all fit within `k`:

``` r

stock <- data.frame(item = c("a", "b", "c", "d", "e"), size = c(4, 4, 4, 6, 9))
wanted <- data.frame(size = 4)

# The default keeps the first ones in the table
nn2_join(wanted, stock, by = "size", k = 2)
#> # A tibble: 2 × 5
#>   size.x item  size.y .neighbor .distance
#>    <dbl> <chr>  <dbl>     <int>     <dbl>
#> 1      4 a          4         1         0
#> 2      4 b          4         2         0

# Keep every row that is tied for the last place
nn2_join(wanted, stock, by = "size", k = 2, ties = "all")
#> # A tibble: 3 × 5
#>   size.x item  size.y .neighbor .distance
#>    <dbl> <chr>  <dbl>     <int>     <dbl>
#> 1      4 a          4         1         0
#> 2      4 b          4         2         0
#> 3      4 c          4         3         0

# Count identical rows as one neighbor
nn2_join(wanted, stock, by = "size", k = 2, ties = "distinct")
#> # A tibble: 2 × 5
#>   size.x item  size.y .neighbor .distance
#>    <dbl> <chr>  <dbl>     <int>     <dbl>
#> 1      4 a          4         1         0
#> 2      4 d          6         2         2
```

`ties = "error"` stops instead, and `ties = "any"` leaves the choice to
RANN.

## Broom verbs

If you are used to broom, set up the search with
[`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md)
first. [`augment()`](https://generics.r-lib.org/reference/augment.html)
gives the outlier score from above in one step:

``` r

fit <- nn2_fit(iris, cols = -Species, k = 5)

augment(fit) |>
  select(Species, .nearest_id, .nearest_distance, .mean_distance) |>
  slice_max(.mean_distance, n = 3)
#> # A tibble: 3 × 4
#>   Species   .nearest_id .nearest_distance .mean_distance
#>   <fct>           <int>             <dbl>          <dbl>
#> 1 virginica         118             0.412          0.836
#> 2 virginica         132             0.412          0.823
#> 3 virginica          85             0.735          0.810

glance(fit)
#> # A tibble: 1 × 7
#>    nobs n_features     k radius scale mean_nearest_distance max_nearest_distance
#>   <int>      <int> <int>  <dbl> <lgl>                 <dbl>                <dbl>
#> 1   150          4     5     NA FALSE                 0.247                0.735
```

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) and
[`augment()`](https://generics.r-lib.org/reference/augment.html) also
take `newdata`, to find neighbors in the stored table for points that
are not in it:

``` r

shop_fit <- nn2_fit(shops, cols = c(east, north), k = 1)
tidy(shop_fit, newdata = homes)
#> # A tibble: 3 × 4
#>   .query_id .neighbor .data_id .distance
#>       <int>     <int>    <int>     <dbl>
#> 1         1         1        1      1.41
#> 2         2         1        2      1.41
#> 3         3         1        2     35.4
```

## Example: fractions close to famous numbers

Which fractions with a numerator and denominator up to 1000 come closest
to $`\sqrt{2}`$, $`e`$, $`\pi`$ and the golden ratio?

``` r

targets <- tibble(
  name = c("sqrt(2)", "e", "pi", "golden ratio"),
  value = c(sqrt(2), exp(1), pi, (1 + sqrt(5)) / 2)
)

fractions <- expand.grid(numer = 1:1000, denom = 1:1000) |>
  mutate(value = numer / denom) |>
  # Keep each fraction in lowest terms
  distinct(value, .keep_all = TRUE)

nn2_join(targets, fractions, by = "value", k = 2) |>
  select(name, numer, denom, .distance)
#> # A tibble: 8 × 4
#>   name         numer denom   .distance
#>   <chr>        <int> <int>       <dbl>
#> 1 sqrt(2)        816   577 0.00000212 
#> 2 sqrt(2)        577   408 0.00000212 
#> 3 e              878   323 0.0000156  
#> 4 e              685   252 0.0000279  
#> 5 pi             355   113 0.000000267
#> 6 pi             732   233 0.0000382  
#> 7 golden ratio   987   610 0.00000120 
#> 8 golden ratio   610   377 0.00000315
```
