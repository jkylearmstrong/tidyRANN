#' Set up a nearest neighbor search for use with broom-style verbs
#'
#' `nn2_fit()` stores a table together with the settings of a search. Use
#' [tidy()][tidy.nn2_fit], [augment()][augment.nn2_fit] and
#' [glance()][glance.nn2_fit] on the result, as you would with a model and the
#' broom package.
#'
#' Nothing is searched until you call one of those verbs, and each call runs its
#' own search.
#'
#' @inheritSection nn2_neighbors How distance is measured
#' @inheritSection nn2_neighbors Ties
#' @inheritSection nn2_neighbors Replacement
#' @inheritParams nn2_neighbors
#' @param exclude_self If `TRUE`, a row of `data` is not returned as its own
#'   neighbor. This does not apply to searches with `newdata`.
#' @return An object of class `nn2_fit`.
#' @export
#' @examples
#' fit <- nn2_fit(iris, cols = -Species, k = 3, scale = TRUE)
#' fit
#'
#' tidy(fit)
#' augment(fit)
#' glance(fit)
nn2_fit <- function(
  data,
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
  check_flag(scale, "scale")
  check_flag(replace, "replace")
  ties <- rlang::arg_match(ties)
  check_flag(exclude_self, "exclude_self")
  structure(
    list(
      data = tibble::as_tibble(dplyr::ungroup(data)),
      cols = select_columns(data, rlang::enquo(cols)),
      k = k,
      radius = radius,
      scale = scale,
      ties = ties,
      replace = replace,
      exclude_self = exclude_self,
      args = list(...)
    ),
    class = "nn2_fit"
  )
}

#' @export
print.nn2_fit <- function(x, ...) {
  cat("<nn2_fit> nearest neighbor search\n")
  cat("Rows:    ", nrow(x$data), "\n", sep = "")
  cat("Columns: ", paste(x$cols, collapse = ", "), "\n", sep = "")
  cat("k:       ", if (is.null(x$k)) "default" else x$k, "\n", sep = "")
  if (!is.null(x$radius)) {
    cat("Radius:  ", x$radius, "\n", sep = "")
  }
  cat("Scaled:  ", if (x$scale) "yes" else "no", "\n", sep = "")
  invisible(x)
}

#' Tidy, augment or glance at a nearest neighbor search
#'
#' These methods follow the conventions of the broom package:
#' * `tidy()` returns one row per match.
#' * `augment()` returns the original rows, with columns that summarize the
#'   neighbors of each.
#' * `glance()` returns a single row that describes the whole search.
#'
#' @param x An object created by [nn2_fit()].
#' @param newdata A data frame of points to find neighbors for. If `NULL`, the
#'   default, the neighbors of each row of the stored table are found within
#'   that table.
#' @param ... Not used.
#' @return A tibble.
#'
#'   `tidy()` has the columns `.query_id`, `.neighbor`, `.data_id` and
#'   `.distance`, as described in [tidy_nn2()].
#'
#'   `augment()` has every row and column of `newdata`, or of the stored table,
#'   and:
#'   * `.n_neighbors`: number of neighbors found. In a radius search this can be
#'     0, and the columns below are then `NA`.
#'   * `.nearest_id`: row number of the nearest neighbor in the stored table.
#'   * `.nearest_distance`: distance to the nearest neighbor.
#'   * `.mean_distance`: mean distance to the neighbors found.
#'
#'   `glance()` has the columns `nobs`, `n_features`, `k`, `radius` (`NA` if not
#'   set), `scale`, `mean_nearest_distance` and `max_nearest_distance`. The last
#'   two summarize the distance from each row of the stored table to its nearest
#'   neighbor, leaving out rows without one.
#' @name nn2_fit-methods
#' @examples
#' fit <- nn2_fit(iris, cols = starts_with("Sepal"), k = 3)
#' new <- data.frame(Sepal.Length = c(5, 6), Sepal.Width = c(3, 3))
#'
#' tidy(fit, newdata = new)
#' augment(fit, newdata = new)
#' glance(fit)
NULL

#' @rdname nn2_fit-methods
#' @export
tidy.nn2_fit <- function(x, newdata = NULL, ...) {
  rlang::check_dots_empty()
  rlang::inject(nn2_neighbors(
    x$data,
    newdata,
    cols = dplyr::all_of(x$cols),
    k = x$k,
    radius = x$radius,
    scale = x$scale,
    ties = x$ties,
    replace = x$replace,
    exclude_self = x$exclude_self,
    !!!x$args
  ))
}

#' @rdname nn2_fit-methods
#' @export
augment.nn2_fit <- function(x, newdata = NULL, ...) {
  rlang::check_dots_empty()
  added <- c(
    ".n_neighbors",
    ".nearest_id",
    ".nearest_distance",
    ".mean_distance"
  )
  if (!is.null(newdata)) {
    check_data_frame(newdata, "newdata")
  }
  rows <- if (is.null(newdata)) {
    x$data
  } else {
    tibble::as_tibble(dplyr::ungroup(newdata))
  }
  clash <- intersect(names(rows), added)
  if (length(clash) > 0) {
    cli::cli_abort(
      "The data already has columns that {.fn augment} adds: {.var {clash}}."
    )
  }

  matches <- tidy(x, newdata = newdata)
  n <- nrow(rows)
  found <- tabulate(matches$.query_id, nbins = n)
  nearest <- matches[matches$.neighbor == 1L, ]
  nearest <- nearest[match(seq_len(n), nearest$.query_id), ]
  total <- numeric(n)
  sums <- rowsum(matches$.distance, matches$.query_id)
  total[as.integer(rownames(sums))] <- sums[, 1]

  dplyr::bind_cols(
    rows,
    tibble::tibble(
      .n_neighbors = found,
      .nearest_id = nearest$.data_id,
      .nearest_distance = nearest$.distance,
      .mean_distance = ifelse(found > 0, total / found, NA_real_)
    )
  )
}

#' @rdname nn2_fit-methods
#' @export
glance.nn2_fit <- function(x, ...) {
  rlang::check_dots_empty()
  matches <- tidy(x)
  nearest <- matches$.distance[matches$.neighbor == 1L]
  any_found <- length(nearest) > 0
  tibble::tibble(
    nobs = nrow(x$data),
    n_features = length(x$cols),
    k = as.integer(
      if (is.null(x$k)) min(10, nrow(x$data) - x$exclude_self) else x$k
    ),
    radius = if (is.null(x$radius)) NA_real_ else as.double(x$radius),
    scale = x$scale,
    mean_nearest_distance = if (any_found) mean(nearest) else NA_real_,
    max_nearest_distance = if (any_found) max(nearest) else NA_real_
  )
}
