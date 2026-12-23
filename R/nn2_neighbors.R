#' Find nearest neighbours between data frames
#'
#' For every row of `query`, find the nearest rows of `data` using
#' [RANN::nn2()], and return the matches as a tibble with one row per
#' query-neighbour pair.
#'
#' @section How distance is measured:
#' Distances are Euclidean. Numeric and logical columns are used as they are,
#' so columns with a large range dominate unless you set `scale = TRUE`.
#' A factor or character column adds 0 to the squared distance when the levels
#' agree, and 1 when they differ. Missing and infinite values are an error.
#'
#' @param data A data frame of points to search in.
#' @param query A data frame of points to find neighbours for. If `NULL`, the
#'   default, the neighbours of each row of `data` are found within `data`.
#' @param cols <[`tidy-select`][dplyr::dplyr_tidy_select]> Columns of `data` to
#'   measure distance on. They must also exist in `query`. Defaults to all
#'   columns.
#' @param k Maximum number of neighbours to find for each query row. Defaults to
#'   10, or to every available row if there are fewer.
#' @param radius If supplied, only return neighbours within this distance. At
#'   most `k` are returned for each query row, so a query row can have fewer
#'   than `k` matches, or none. With `scale = TRUE`, the radius is in
#'   standardised units.
#' @param scale If `TRUE`, standardise each numeric column by the mean and
#'   standard deviation it has in `data`. Factor and character columns are left
#'   alone.
#' @param exclude_self If `TRUE`, a row is not returned as its own neighbour.
#'   This only applies when `query` is `NULL`.
#' @param ... Other arguments passed to [RANN::nn2()]: `treetype`, `searchtype`
#'   and `eps`. `treetype = "bd"` is an error if the points searched contain
#'   duplicates, because it would crash R.
#' @return A tibble with columns `.query_id`, `.neighbor`, `.data_id` and
#'   `.distance`, as described in [tidy_nn2()].
#' @seealso [nn2_join()] to get the matched rows themselves.
#' @export
#' @examples
#' # Neighbours of each flower among the other flowers
#' nn2_neighbors(iris, cols = -Species, k = 3)
#'
#' # Neighbours of new points
#' new <- data.frame(Sepal.Length = c(5, 6), Sepal.Width = c(3, 3))
#' nn2_neighbors(iris, new, cols = starts_with("Sepal"), k = 2)
#'
#' # Everything within a radius
#' nn2_neighbors(iris, new, cols = starts_with("Sepal"), k = 150, radius = 0.15)
nn2_neighbors <- function(data, query = NULL, cols = dplyr::everything(),
                          k = NULL, radius = NULL, scale = FALSE,
                          exclude_self = TRUE, ...) {
  check_data_frame(data, "data")
  if (!is.null(query)) check_data_frame(query, "query")
  check_flag(exclude_self, "exclude_self")

  cols <- select_columns(data, rlang::enquo(cols))
  if (!is.null(query)) check_columns(query, cols, "query")

  search_neighbors(
    data = as.list(data)[cols],
    query = as.list(if (is.null(query)) data else query)[cols],
    n_data = nrow(data),
    k = k, radius = radius, scale = scale,
    exclude_self = is.null(query) && exclude_self,
    ...
  )
}

# The search behind `nn2_neighbors()` and `nn2_join()`. `data` and `query` are
# lists of columns with the same names, in the same order.
search_neighbors <- function(data, query, n_data, k, radius, scale,
                             exclude_self = FALSE, ...,
                             call = rlang::caller_env()) {
  check_flag(scale, "scale", call)
  if (!is.null(radius) && !(is_number(radius) && radius > 0)) {
    rlang::abort("`radius` must be a single positive number.", call = call)
  }

  k_supplied <- !is.null(k)
  n_available <- n_data - exclude_self
  if (n_available < 1) {
    rlang::abort("There are no rows to search for neighbours.", call = call)
  }
  if (!k_supplied) {
    k <- min(10, n_available)
  } else if (!(is_number(k) && k >= 1 && k == round(k))) {
    rlang::abort("`k` must be a single positive whole number.", call = call)
  } else if (k > n_available) {
    rlang::abort(
      sprintf("`k` is %s, but only %s rows are available as neighbours.",
              format(k), format(n_available)),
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
    # One extra slot, because a point is normally its own nearest neighbour
    k = k + exclude_self,
    ...
  )
  if (!is.null(radius)) {
    args$searchtype <- "radius"
    args$radius <- radius
  }
  out <- tidy_nn2(do.call(run_nn2, c(args, call = call)))

  if (exclude_self) {
    out <- out[out$.data_id != out$.query_id, ]
    # Renumber, as the row removed can be at any rank when there are duplicates
    out$.neighbor <- sequence(rle(out$.query_id)$lengths)
    out <- out[out$.neighbor <= k, ]
  }

  if (!is.null(radius) && !k_supplied && k < n_available && any(out$.neighbor == k)) {
    rlang::warn(c(
      sprintf("Some query rows reached the default limit of %s neighbours.", k),
      i = "There may be more within `radius`. Set `k` to choose the limit."
    ))
  }
  out
}

# Call `RANN::nn2()`, but stop first where it would crash the R session: building
# a bd tree on duplicated points recurses until the C stack overflows (seen with
# RANN 2.6.3).
run_nn2 <- function(data, query, k, treetype = "kd", ..., call = rlang::caller_env()) {
  if (startsWith("bd", treetype[1]) && anyDuplicated(data)) {
    rlang::abort(
      c(
        "`treetype = \"bd\"` cannot be used on data with duplicated points.",
        i = "Use the default `treetype = \"kd\"`, or remove the duplicates."
      ),
      call = call
    )
  }
  RANN::nn2(data = data, query = query, k = k, treetype = treetype, ...)
}

select_columns <- function(data, cols, call = rlang::caller_env()) {
  selected <- names(tidyselect::eval_select(
    cols, data, allow_rename = FALSE, error_call = call
  ))
  if (length(selected) == 0) {
    rlang::abort("`cols` must select at least one column.", call = call)
  }
  selected
}

empty_neighbors <- function() {
  tibble::tibble(
    .query_id = integer(), .neighbor = integer(),
    .data_id = integer(), .distance = double()
  )
}

is_number <- function(x) {
  is.numeric(x) && length(x) == 1 && is.finite(x)
}

check_flag <- function(x, arg, call = rlang::caller_env()) {
  if (!rlang::is_bool(x)) {
    rlang::abort(sprintf("`%s` must be `TRUE` or `FALSE`.", arg), call = call)
  }
}

check_data_frame <- function(x, arg, call = rlang::caller_env()) {
  if (!is.data.frame(x)) {
    rlang::abort(sprintf("`%s` must be a data frame.", arg), call = call)
  }
}

check_columns <- function(x, cols, arg, call = rlang::caller_env()) {
  missing <- setdiff(cols, names(x))
  if (length(missing) > 0) {
    rlang::abort(
      sprintf("`%s` is missing these columns: %s.", arg,
              paste0("`", missing, "`", collapse = ", ")),
      call = call
    )
  }
}
