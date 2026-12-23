# Package index

## Find neighbors

- [`nn2_neighbors()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_neighbors.md)
  : Find nearest neighbors between data frames
- [`nn2_join()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_join.md)
  : Join two data frames by nearest neighbor
- [`nn2_tibble()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_tibble.md)
  : Match cases to their nearest controls

## Broom verbs

- [`nn2_fit()`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit.md)
  : Set up a nearest neighbor search for use with broom-style verbs
- [`tidy(`*`<nn2_fit>`*`)`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit-methods.md)
  [`augment(`*`<nn2_fit>`*`)`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit-methods.md)
  [`glance(`*`<nn2_fit>`*`)`](https://jkylearmstrong.github.io/tidyRANN/reference/nn2_fit-methods.md)
  : Tidy, augment or glance at a nearest neighbor search

## Inspect the matches

- [`match_table()`](https://jkylearmstrong.github.io/tidyRANN/reference/match_table.md)
  : See each query next to its neighbors
- [`autoplot(`*`<nn2_fit>`*`)`](https://jkylearmstrong.github.io/tidyRANN/reference/autoplot.nn2_fit.md)
  : Plot the matches of a nearest neighbor search

## Work with RANN output

- [`tidy_nn2()`](https://jkylearmstrong.github.io/tidyRANN/reference/tidy_nn2.md)
  :

  Turn raw
  [`RANN::nn2()`](https://jefferislab.github.io/RANN/reference/nn2.html)
  output into a tibble

## Example data

- [`admissions`](https://jkylearmstrong.github.io/tidyRANN/reference/admissions.md)
  : Simulated hospital admissions
