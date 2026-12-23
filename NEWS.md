# tidyRANN 0.0.1.9000

## New functions

* `nn2_neighbors()` finds nearest neighbors between data frames, or within one,
  and returns one row per match. Columns are chosen with tidy-select, and it
  supports radius searches and standardization.
* `nn2_join()` joins two data frames by nearest neighbor.
* `nn2_fit()` stores a table and the settings of a search, with broom-style
  `tidy()`, `augment()` and `glance()` methods.
* `tidy_nn2()` turns the raw output of `RANN::nn2()` into a tibble.
* `match_table()` puts each query next to its neighbors, and an `autoplot()`
  method plots the matches or their distances.
* The search functions take a `replace` argument. With `replace = FALSE`, each
  row is matched at most once, with the closest pairs first.
* The search functions take a `ties` argument that says what to do with
  duplicated rows and other ties: `"first"` (the default), `"all"`,
  `"distinct"`, `"error"` or `"any"`.

## Changes to `nn2_tibble()`

* New `ties` and `replace` arguments. The defaults keep results as they were.
* A radius search (`searchtype = "radius"`) no longer returns rows with
  `.control_id = 0` and a distance of about 1.3e154 for unfilled slots.
* An empty `case` now gives an empty result instead of matches for cases that do
  not exist.
* Missing and infinite values in `features` now give an error that names the
  features, instead of "subscript out of bounds" or "foreign function call".
* A factor or character feature with a single value, such as sex in an
  all-female cohort, no longer fails with an error about contrasts. It has no
  effect on the matches.
* It is now an error if `control` already has a `.case_id`, `.match_number`,
  `.control_id` or `.distance` column. The first, second and last used to be
  renamed in the result, and `.control_id` was overwritten.
* `num_neighbors` must be a whole number. 2.5 used to be treated as 2.
* It is now an error to name a feature twice, which used to count it twice.
* Distances between factor levels no longer depend on `options("contrasts")`.
* `treetype = "bd"` no longer ends the R session when `control` has duplicated
  points.
* A grouped `control` is now ungrouped first. Its rows used to be numbered within
  each group, which returned the wrong controls.

## Documentation

* New vignettes: `vignette("tidyRANN")` and `vignette("choosing-settings")`.

## Dependencies

* purrr, stringr and tidyr are no longer imported, and tidymodels and tidyverse
  are no longer suggested. cli, generics and tidyselect are now imported.
* R 4.1 or later is now enough, down from R 4.5.
