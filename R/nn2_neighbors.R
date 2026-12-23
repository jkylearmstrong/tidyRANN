#' Find nearest neighbors between data frames
#'
#' For every row of `query`, find the nearest rows of `data` using
#' [RANN::nn2()], and return the matches as a tibble with one row per
#' query-neighbor pair.
#'
#' @section How distance is measured:
#' Distances are Euclidean. Numeric and logical columns are used as they are,
#' so columns with a large range dominate unless you set `scale = TRUE`.
#' A factor or character column adds 0 to the squared distance when the levels
#' agree, and 1 when they differ. Missing and infinite values are an error.
#'
#' @section Ties:
#' Several rows can be equally far from a query, most often because they are
#' identical in the columns compared. When they do not all fit within `k`,
#' `ties` decides what happens:
#' * `"first"` keeps the rows that come first in the table, so there are never
#'   more than `k` neighbors.
#' * `"all"` keeps every row tied for the last place, so there can be more than
#'   `k` neighbors, as with `with_ties = TRUE` in [dplyr::slice_min()].
#' * `"distinct"` counts identical rows as one neighbor and returns the first of
#'   them, so copies do not use up `k`. Ties between rows that differ go to the
#'   first.
#' * `"error"` stops, so that you can decide.
#' * `"any"` leaves the choice to [RANN::nn2()]. It is the fastest, but which of
#'   the tied rows you get is arbitrary.
#'
#' Tied neighbors are ranked in row order, except with `"any"`. Distances only
#' count as tied if they are exactly equal, and with `eps > 0` some ties can be
#' missed.
#'
#' @section Replacement:
#' With `replace = FALSE`, each row of the searched table is matched at most
#' once. The closest pair is matched first, then the next closest among the rows
#' that are left, and so on. Every query gets its first neighbor before any gets
#' a second. Exact ties go to the query that comes first, and then to the first
#' row.
#'
#' This is greedy matching. It does not minimize the total distance, and a query
#' can end up with a neighbor that is far away, or with none once the rows run
#' out. Set `radius` to rule out poor matches. `ties` must be `"first"` or
#' `"any"`, which then do the same.
#'
#' @param data A data frame of points to search in.
#' @param query A data frame of points to find neighbors for. If `NULL`, the
#'   default, the neighbors of each row of `data` are found within `data`.
#' @param cols <[`tidy-select`][dplyr::dplyr_tidy_select]> Columns of `data` to
#'   measure distance on. They must also exist in `query`. Defaults to all
#'   columns.
#' @param k Number of neighbors to find for each query row. Defaults to 10, or
#'   to every available row if there are fewer.
#' @param radius If supplied, only return neighbors within this distance. `k`
#'   still applies, so a query row can have fewer than `k` matches, or none.
#'   With `scale = TRUE`, the radius is in standardized units.
#' @param scale If `TRUE`, standardize each numeric column by the mean and
#'   standard deviation it has in `data`. Factor and character columns are left
#'   alone.
#' @param ties What to do when rows are tied for the last of the `k` places:
#'   `"first"` (the default), `"all"`, `"distinct"`, `"error"` or `"any"`. See
#'   the section on ties.
#' @param replace If `TRUE`, the default, a row can be the neighbor of several
#'   query rows. If `FALSE`, each row is used at most once. See the section on
#'   replacement.
#' @param exclude_self If `TRUE`, a row is not returned as its own neighbor.
#'   This only applies when `query` is `NULL`.
#' @param ... Other arguments passed to [RANN::nn2()]: `treetype`, `searchtype`
#'   and `eps`.
#' @return A tibble with columns `.query_id`, `.neighbor`, `.data_id` and
#'   `.distance`, as described in [tidy_nn2()].
#' @seealso [nn2_join()] to get the matched rows themselves.
#' @export
#' @examples
#' # Neighbors of each flower among the other flowers
#' nn2_neighbors(iris, cols = -Species, k = 3)
#'
#' # Neighbors of new points
#' new <- data.frame(Sepal.Length = c(5, 6), Sepal.Width = c(3, 3))
#' nn2_neighbors(iris, new, cols = starts_with("Sepal"), k = 2)
#'
#' # Everything within a radius
#' nn2_neighbors(iris, new, cols = starts_with("Sepal"), k = 150, radius = 0.15)
nn2_neighbors <- function(
  data,
  query = NULL,
  cols = dplyr::everything(),
  k = NULL,
  radius = NULL,
  scale = FALSE,
  ties = c("first", "all", "distinct", "error", "any"),
  replace = TRUE,
  exclude_self = TRUE,
  ...
) {
  check_data_frame(data, "data")
  if (!is.null(query)) {
    check_data_frame(query, "query")
  }
  ties <- rlang::arg_match(ties)
  check_flag(exclude_self, "exclude_self")

  cols <- select_columns(data, rlang::enquo(cols))
  if (!is.null(query)) {
    check_columns(query, cols, "query")
  }

  search_neighbors(
    data = as.list(data)[cols],
    query = as.list(if (is.null(query)) data else query)[cols],
    n_data = nrow(data),
    k = k,
    radius = radius,
    scale = scale,
    ties = ties,
    replace = replace,
    exclude_self = is.null(query) && exclude_self,
    ...
  )
}

# The search behind `nn2_neighbors()` and `nn2_join()`. `data` and `query` are
# lists of columns with the same names, in the same order.
search_neighbors <- function(
  data,
  query,
  n_data,
  k,
  radius,
  scale,
  ties,
  replace,
  exclude_self = FALSE,
  ...,
  call = rlang::caller_env()
) {
  check_flag(scale, "scale", call)
  check_flag(replace, "replace", call)
  if (!is.null(radius) && !(is_number(radius) && radius > 0)) {
    cli::cli_abort(
      "{.arg radius} must be a single positive number.",
      call = call
    )
  }

  k_supplied <- !is.null(k)
  n_available <- n_data - exclude_self
  if (n_available < 1) {
    cli::cli_abort(
      "There are no rows to search for neighbors.",
      call = call
    )
  }
  if (!k_supplied) {
    k <- min(10, n_available)
  } else if (!(is_number(k) && k >= 1 && k == round(k))) {
    cli::cli_abort(
      "{.arg k} must be a single positive whole number.",
      call = call
    )
  } else if (k > n_available) {
    cli::cli_abort(
      "{.arg k} is {k}, but only {n_available} row{?s} {?is/are} available as
      neighbors.",
      call = call
    )
  }

  features <- feature_matrices(data, query, scale = scale, call = call)
  if (nrow(features$query) == 0) {
    return(empty_neighbors())
  }

  args <- list(
    data = features$data,
    query = features$query,
    k = k,
    ties = ties,
    replace = replace,
    self = if (exclude_self) seq_len(n_data),
    call = call,
    ...
  )
  if (!is.null(radius)) {
    args$searchtype <- "radius"
    args$radius <- radius
  }
  out <- do.call(find_matches, args)

  if (
    !is.null(radius) &&
      !k_supplied &&
      k < n_available &&
      any(out$.neighbor == k)
  ) {
    cli::cli_warn(c(
      "Some query rows reached the default limit of {k} neighbor{?s}.",
      i = "There may be more within {.arg radius}. Set {.arg k} to choose the
           limit."
    ))
  }
  out
}

select_columns <- function(data, cols, call = rlang::caller_env()) {
  selected <- names(tidyselect::eval_select(
    cols,
    data,
    allow_rename = FALSE,
    error_call = call
  ))
  if (length(selected) == 0) {
    cli::cli_abort(
      "{.arg cols} must select at least one column.",
      call = call
    )
  }
  selected
}
