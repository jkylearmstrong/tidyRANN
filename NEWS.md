# tidyRANN 0.0.1.9000

## New functions

* `nn2_neighbors()` finds nearest neighbors between data frames, or within one,
  and returns one row per match. Columns are chosen with tidy-select, and it
  supports radius searches and standardization.
* `nn2_join()` joins two data frames by nearest neighbor.
* `nn2_fit()` stores a table and the settings of a search, with broom-style
  `tidy()`, `augment()` and `glance()` methods.
* `tidy_nn2()` turns the raw output of `RANN::nn2()` into a tibble.

## Changes to `nn2_tibble()`

* A radius search (`searchtype = "radius"`) no longer returns rows with
  `.control_id = 0` and a distance of about 1.3e154 for unfilled slots.
* An empty `case` now gives an empty result instead of matches for cases that do
  not exist.
* Missing values in `features` now give a clear error instead of "subscript out
  of bounds".
* `treetype = "bd"` now gives an error when `control` has duplicated points,
  because `RANN::nn2()` crashes R in that case.
* A grouped `control` is now ungrouped first. Its rows used to be numbered within
  each group, which returned the wrong controls.

## Dependencies

* purrr, stringr and tidyr are no longer imported, and tidymodels and tidyverse
  are no longer suggested. cli, generics and tidyselect are now imported.
* R 4.1 or later is now enough, down from R 4.5.
