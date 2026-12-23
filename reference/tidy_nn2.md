# Turn raw `RANN::nn2()` output into a tibble

[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html)
returns a list of two matrices, with one row per query point and one
column per neighbor. `tidy_nn2()` reshapes them into a single long
tibble with one row per query-neighbor pair.

## Usage

``` r
tidy_nn2(x)
```

## Arguments

- x:

  A list returned by
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html),
  with elements `nn.idx` and `nn.dists`.

## Value

A tibble, ordered by query and then by neighbor, with columns:

- `.query_id`: row number in the `query` table.

- `.neighbor`: rank of the neighbor, where 1 is the nearest.

- `.data_id`: row number in the `data` table.

- `.distance`: Euclidean distance between the two points.

## Details

In a radius search,
[`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html)
pads the slots it could not fill with index `0` and a very large
distance. These are not neighbors, so they are dropped.

## See also

[`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md)
to search data frames directly.

## Examples

``` r
x <- as.matrix(iris[1:4])
tidy_nn2(RANN::nn2(x, k = 3))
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
