#' Match cases to their nearest controls
#'
#' For each row of `case`, find the rows of `control` that are closest to it,
#' using [RANN::nn2()].
#'
#' Factor and character features are expanded with [stats::model.matrix()], so two
#' different levels are 1 apart if one of them is the reference level, and
#' `sqrt(2)` apart otherwise. [nn2_join()] treats all levels alike. It also
#' returns the columns of `case`, and can standardise the features.
#'
#' @param case A data frame containing the case data.
#' @param control A data frame containing the control data.
#' @param num_neighbors The number of nearest neighbors to find.
#' @param features A character vector of feature names to be used for matching.
#'   They must not contain missing values.
#' @param ... Additional arguments to be passed to the [RANN::nn2()] function.
#' @param .debug If `TRUE`, start the [browser()] at the top of the function.
#' @return A `tibble` with one row per match. `.case_id` and `.control_id` are row
#'   numbers in `case` and `control`, `.match_number` ranks the matches of a case
#'   from the nearest, and `.distance` is the distance between the two. The
#'   columns of `control` follow. In a radius search, a case has only as many
#'   rows as there are controls within the radius.
#' @export
#' @examples
#' set.seed(1)
#' case_data <- data.frame(age = c(34, 61), bmi = c(22.5, 30.1))
#' control_data <- data.frame(
#'   id = 1:1000,
#'   age = runif(1000, 18, 90),
#'   bmi = rnorm(1000, 26, 4)
#' )
#'
#' nn2_tibble(case_data, control_data, num_neighbors = 3, features = c("age", "bmi"))
nn2_tibble <- function(case, control, num_neighbors, features, ..., .debug = FALSE) {

  if (.debug) {
    browser()
  }

  stopifnot(is.data.frame(case), is.data.frame(control))
  if (missing(features) || length(features) == 0) {
    stop("'features' must be a character vector of column names to use for matching")
  }
  if (!all(features %in% names(case))) {
    stop("Some features are missing from 'case'")
  }
  if (!all(features %in% names(control))) {
    stop("Some features are missing from 'control'")
  }

  n_cases <- nrow(case)
  n_controls <- nrow(control)
  if (n_controls == 0) stop("'control' must have at least one row")
  if (!is.numeric(num_neighbors) || as.integer(num_neighbors) < 1) stop("'num_neighbors' must be a positive integer")

  all_data.features <- dplyr::bind_rows(
    tibble::as_tibble(dplyr::ungroup(case))[features],
    tibble::as_tibble(dplyr::ungroup(control))[features]
  )
  if (anyNA(all_data.features)) {
    stop("'features' must not contain missing values in 'case' or 'control'")
  }

  # Build model matrix and safely remove intercept if present
  all_data.M <- stats::model.matrix(~., data = all_data.features)
  if ("(Intercept)" %in% colnames(all_data.M)) {
    all_data.M <- all_data.M[, colnames(all_data.M) != "(Intercept)", drop = FALSE]
  }

  case_data.M <- all_data.M[seq_len(n_cases), , drop = FALSE]
  control_data.M <- all_data.M[n_cases + seq_len(n_controls), , drop = FALSE]

  if (n_cases == 0) {
    RANN_results <- empty_neighbors()
  } else {
    RANN_results <- tidy_nn2(RANN::nn2(
      data = control_data.M,
      query = case_data.M,
      k = as.integer(num_neighbors),
      ...
    ))
  }
  names(RANN_results) <- c(".case_id", ".match_number", ".control_id", ".distance")

  matched_controls <- RANN_results %>%
    dplyr::left_join(
      control %>% dplyr::ungroup() %>% dplyr::mutate(.control_id = dplyr::row_number()),
      by = ".control_id"
    )

  return(matched_controls)
}
