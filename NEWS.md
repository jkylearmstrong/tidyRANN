# tidyRANN 0.0.1.9000

* `citation("tidyRANN")` now gives the author and the website of the package,
  and `CITATION.cff` lets GitHub show the same citation.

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
* It is now an error to name a feature twice, which used to count it twice.
* Distances between factor levels no longer depend on `options("contrasts")`.
* `treetype = "bd"` no longer ends the R session when `control` has duplicated
  points.
* A grouped `control` is now ungrouped first. Its rows used to be numbered within
  each group, which returned the wrong controls.
* A factor or character feature with a single value, such as the sex of an
  all-female cohort, no longer fails with an error about contrasts.
* A `control` with a column called `.case_id`, `.match_number`, `.control_id` or
  `.distance` is now an error. The columns of the result used to be renamed or
  overwritten without a warning.
* `num_neighbors` must now be a whole number. 2.5 used to be treated as 2.

## Documentation

* New vignettes: `vignette("tidyRANN")`, `vignette("choosing-settings")` and
  `vignette("case-control")`, a matched case-control study.
* New `admissions` data, with 5,000 simulated patients.

## Dependencies

* purrr, stringr and tidyr are no longer imported, and tidymodels and tidyverse
  are no longer suggested. cli, generics and tidyselect are now imported.
* R 4.1 or later is now enough, down from R 4.5.
