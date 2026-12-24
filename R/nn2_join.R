#' Join two data frames by nearest neighbor
#'
#' `nn2_join()` works like a dplyr join, except that rows match when they are
#' close rather than when they are equal. Each row of `x` is joined to its `k`
#' nearest rows of `y`.
#'
#' @inheritSection nn2_neighbors How distance is measured
#' @inheritSection nn2_neighbors Ties
#' @inheritSection nn2_neighbors Replacement
#'
#' @param x,y Data frames. Neighbors are found in `y` for every row of `x`.
#' @param by A character vector of columns to measure distance on. Use a named
#'   vector when the names differ, so `by = c("a" = "b")` compares `x$a` with
#'   `y$b`.
#' @param k Number of neighbors to find for each row of `x`.
#' @param radius If supplied, only match rows of `y` within this distance.
#' @param type With `"inner"`, the default, rows of `x` that have no neighbor
#'   within `radius` are dropped. With `"left"` they are kept, with `NA` in the
#'   columns that come from `y`. The two are the same when there is no `radius`.
#' @param scale If `TRUE`, standardize each numeric column by the mean and
#'   standard deviation it has in `y`.
#' @param suffix Suffixes that tell apart columns that appear in both tables.
#' @inheritParams nn2_neighbors
#' @return A tibble with all columns of `x`, all columns of `y`, and:
#'   * `.neighbor`: rank of the neighbor, where 1 is the nearest.
#'   * `.distance`: distance between the two rows.
#'
#'   Unlike an equality join, the `by` columns of both tables are kept, because
#'   their values usually differ. Any grouping is dropped.
#' @seealso [nn2_neighbors()] to get row numbers instead of joined rows.
#' @export
#' @examples
#' shops <- data.frame(
#'   shop = c("A", "B", "C"),
#'   east = c(0, 5, 9),
#'   north = c(0, 5, 1)
#' )
#' homes <- data.frame(home = 1:3, east = c(1, 6, 30), north = c(1, 4, 30))
#'
#' # The nearest shop to each home
#' nn2_join(homes, shops, by = c("east", "north"), k = 1)
#'
#' # Only shops within 5 units, keeping homes that have none
#' nn2_join(
#'   homes,
#'   shops,
#'   by = c("east", "north"),
#'   k = 3,
#'   radius = 5,
#'   type = "left"
#' )
nn2_join <- function(
  x,
  y,
  by,
  k = 1,
  radius = NULL,
  type = c("inner", "left"),
  scale = FALSE,
  ties = c("first", "all", "distinct", "error", "any"),
  replace = TRUE,
  suffix = c(".x", ".y"),
  ...
) {
  check_data_frame(x, "x")
  check_data_frame(y, "y")
  type <- rlang::arg_match(type)
  ties <- rlang::arg_match(ties)
  by <- join_columns(by)
  check_columns(x, by$x, "x")
  check_columns(y, by$y, "y")
  # Work out the names first, so that a clash fails before a long search
  new_names <- join_names(names(x), names(y), suffix)

  matches <- search_neighbors(
    data = stats::setNames(as.list(y)[by$y], by$x),
    query = as.list(x)[by$x],
    n_data = nrow(y),
    k = k,
    radius = radius,
    scale = scale,
    ties = ties,
    replace = replace,
    ...
  )

  if (type == "left") {
    all_x <- tibble::tibble(.query_id = seq_len(nrow(x)))
    matches <- dplyr::left_join(all_x, matches, by = ".query_id")
  }

  out_x <- tibble::as_tibble(dplyr::ungroup(x))[matches$.query_id, ]
  out_y <- tibble::as_tibble(dplyr::ungroup(y))[matches$.data_id, ]
  names(out_x) <- new_names$x
  names(out_y) <- new_names$y
  dplyr::bind_cols(out_x, out_y, matches[c(".neighbor", ".distance")])
}

# Split `by` into the columns of x and the columns of y that it pairs up
join_columns <- function(by, call = rlang::caller_env()) {
  if (missing(by) || !is.character(by) || length(by) == 0 || anyNA(by)) {
    cli::cli_abort(
      "{.arg by} must be a character vector of column names.",
      call = call
    )
  }
  by_y <- unname(by)
  by_x <- if (is.null(names(by))) {
    by_y
  } else {
    ifelse(names(by) == "", by_y, names(by))
  }
  if (anyDuplicated(data.frame(by_x, by_y))) {
    cli::cli_abort(
      "{.arg by} must not repeat the same pair of columns.",
      call = call
    )
  }
  list(x = by_x, y = by_y)
}

# Add the suffixes to the names that appear in both tables
join_names <- function(names_x, names_y, suffix, call = rlang::caller_env()) {
  if (!is.character(suffix) || length(suffix) != 2 || anyNA(suffix)) {
    cli::cli_abort(
      "{.arg suffix} must be a character vector of length 2.",
      call = call
    )
  }
  shared <- intersect(names_x, names_y)
  in_both_x <- names_x %in% shared
  in_both_y <- names_y %in% shared
  names_x[in_both_x] <- paste0(names_x[in_both_x], suffix[1])
  names_y[in_both_y] <- paste0(names_y[in_both_y], suffix[2])

  names_out <- c(names_x, names_y, ".neighbor", ".distance")
  if (anyDuplicated(names_out)) {
    clash <- unique(names_out[duplicated(names_out)])
    cli::cli_abort(
      c(
        "The result would have duplicated columns: {.var {clash}}.",
        i = "Rename these columns, or choose a different {.arg suffix}."
      ),
      call = call
    )
  }
  list(x = names_x, y = names_y)
}
