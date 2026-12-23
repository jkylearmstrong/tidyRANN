#' See each query next to its neighbors
#'
#' `match_table()` runs the search set up by [nn2_fit()] and lays out the values
#' of each query row together with those of its neighbors, so that you can judge
#' the matches by eye.
#'
#' @param x An object created by [nn2_fit()].
#' @inheritParams nn2_fit-methods
#' @param layout How to lay out the table:
#'   * `"wide"`, the default, has one row per match, with the two values of each
#'     column next to each other.
#'   * `"long"` has one row for each query, followed by one row for each of its
#'     neighbors.
#' @return A tibble. The columns that were compared come first, followed by any
#'   others. Queries without a neighbor are included, so you can see which ones
#'   they are.
#'
#'   With `layout = "wide"`, it has the columns `.query_id`, `.neighbor`,
#'   `.data_id` and `.distance`, and then a pair of columns that end in `_query`
#'   and `_neighbor` for each column of the data.
#'
#'   With `layout = "long"`, it has the columns `.query_id`, `.role` (`"query"`
#'   or `"neighbor"`), `.neighbor` (0 for the query), `.row_id` (row number in
#'   the table that the row comes from) and `.distance`, and then the columns of
#'   the data. Columns whose type differs between the tables become character.
#'   The data must not already have columns with the names listed here.
#' @seealso [autoplot()][autoplot.nn2_fit] to plot the matches.
#' @export
#' @examples
#' cases <- data.frame(age = c(34, 61), bmi = c(22.5, 30.1))
#' controls <- data.frame(
#'   id = 1:5,
#'   age = c(30, 36, 60, 65, 70),
#'   bmi = c(23, 22, 31, 29, 25)
#' )
#' fit <- nn2_fit(controls, cols = c(age, bmi), k = 2)
#'
#' match_table(fit, newdata = cases)
#' match_table(fit, newdata = cases, layout = "long")
match_table <- function(x, newdata = NULL, layout = c("wide", "long")) {
  if (!inherits(x, "nn2_fit")) {
    cli::cli_abort("{.arg x} must be created by {.fn nn2_fit}.")
  }
  layout <- rlang::arg_match(layout)

  matches <- tidy(x, newdata = newdata)
  query <- query_table(x, newdata)
  cols <- union(x$cols, union(names(query), names(x$data)))
  if (layout == "wide") {
    match_table_wide(matches, query, x$data, cols)
  } else {
    added <- c(".query_id", ".role", ".neighbor", ".row_id", ".distance")
    check_reserved(x$data, added, "match_table", "data")
    check_reserved(query, added, "match_table", "newdata")
    match_table_long(matches, query, x$data, cols)
  }
}

query_table <- function(x, newdata) {
  if (is.null(newdata)) {
    x$data
  } else {
    tibble::as_tibble(dplyr::ungroup(newdata))
  }
}

match_table_wide <- function(matches, query, data, cols) {
  all_queries <- tibble::tibble(.query_id = seq_len(nrow(query)))
  matches <- dplyr::left_join(all_queries, matches, by = ".query_id")
  query <- query[matches$.query_id, ]
  data <- data[matches$.data_id, ]
  names(query) <- paste0(names(query), "_query")
  names(data) <- paste0(names(data), "_neighbor")

  pairs <- as.vector(rbind(paste0(cols, "_query"), paste0(cols, "_neighbor")))
  values <- dplyr::bind_cols(query, data)
  dplyr::bind_cols(matches, values[intersect(pairs, names(values))])
}

match_table_long <- function(matches, query, data, cols) {
  for (col in intersect(names(query), names(data))) {
    if (!can_combine(query[[col]], data[[col]])) {
      query[[col]] <- as.character(query[[col]])
      data[[col]] <- as.character(data[[col]])
    }
  }
  query_rows <- tibble::tibble(
    .query_id = seq_len(nrow(query)),
    .role = "query",
    .neighbor = 0L,
    .row_id = seq_len(nrow(query)),
    .distance = NA_real_
  )
  neighbor_rows <- tibble::tibble(
    .query_id = matches$.query_id,
    .role = "neighbor",
    .neighbor = matches$.neighbor,
    .row_id = matches$.data_id,
    .distance = matches$.distance
  )
  out <- dplyr::bind_rows(
    dplyr::bind_cols(query_rows, query),
    dplyr::bind_cols(neighbor_rows, data[matches$.data_id, ])
  )
  out[order(out$.query_id, out$.neighbor), c(names(query_rows), cols)]
}

can_combine <- function(x, y) {
  is_number <- function(x) !is.object(x) && (is.numeric(x) || is.logical(x))
  is_text <- function(x) is.factor(x) || is.character(x)
  (is_number(x) && is_number(y)) ||
    (is_text(x) && is_text(y)) ||
    identical(class(x), class(y))
}
