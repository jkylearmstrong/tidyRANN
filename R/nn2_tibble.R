#' Match cases to their nearest controls
#'
#' For each row of `case`, find the rows of `control` that are closest to it,
#' using [RANN::nn2()].
#'
#' Factor and character features are expanded with [stats::model.matrix()], so
#' two different levels are 1 apart if one of them is the reference level, and
#' `sqrt(2)` apart otherwise. [nn2_join()] treats all levels alike. It also
#' returns the columns of `case`, and can standardize the features.
#'
#' @param case A data frame containing the case data.
#' @param control A data frame containing the control data. It must not have
#'   columns named `.case_id`, `.match_number`, `.control_id` or `.distance`,
#'   because the result adds them.
#' @param num_neighbors The number of nearest neighbors to find, a whole number.
#' @param features A character vector of feature names to be used for matching.
#'   They must not contain missing values.
#' @param ... Additional arguments to be passed to the [RANN::nn2()] function.
#' @param ties What to do when controls are tied for the last of the
#'   `num_neighbors` places. The default, `"any"`, leaves the choice to
#'   [RANN::nn2()]. See [nn2_neighbors()] for the other options.
#' @param replace If `TRUE`, the default, a control can be matched to several
#'   cases. If `FALSE`, each control is used at most once, with the closest
#'   pairs matched first. See [nn2_neighbors()] for details.
#' @param .debug If `TRUE`, start the [browser()] at the top of the function.
#' @return A `tibble` with one row per match. `.case_id` and `.control_id` are
#'   row numbers in `case` and `control`, `.match_number` ranks the matches of a
#'   case from the nearest, and `.distance` is the distance between the two. The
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
#' nn2_tibble(
#'   case_data,
#'   control_data,
#'   num_neighbors = 3,
#'   features = c("age", "bmi")
#' )
nn2_tibble <- function(
  case,
  control,
  num_neighbors,
  features,
  ...,
  ties = c("any", "first", "all", "distinct", "error"),
  replace = TRUE,
  .debug = FALSE
) {
  if (.debug) {
    browser()
  }

  check_data_frame(case, "case")
  check_data_frame(control, "control")
  ties <- rlang::arg_match(ties)
  check_flag(replace, "replace")
  if (missing(features) || !is.character(features) || length(features) == 0) {
    cli::cli_abort(
      "{.arg features} must be a character vector of column names."
    )
  }
  check_columns(case, features, "case")
  check_columns(control, features, "control")

  added <- c(".case_id", ".match_number", ".control_id", ".distance")
  clash <- intersect(names(control), added)
  if (length(clash) > 0) {
    cli::cli_abort(c(
      "{.arg control} already has columns that {.fn nn2_tibble} adds:
      {.var {clash}}.",
      i = "Rename or remove them first."
    ))
  }

  n_cases <- nrow(case)
  n_controls <- nrow(control)
  if (n_controls == 0) {
    cli::cli_abort("{.arg control} must have at least one row.")
  }
  if (
    !is_number(num_neighbors) ||
      num_neighbors < 1 ||
      num_neighbors != round(num_neighbors)
  ) {
    cli::cli_abort("{.arg num_neighbors} must be a positive whole number.")
  }
  if (num_neighbors > n_controls) {
    cli::cli_abort(
      "{.arg num_neighbors} is {num_neighbors}, but {.arg control} only has
      {n_controls} row{?s}."
    )
  }

  case <- tibble::as_tibble(dplyr::ungroup(case))
  control <- tibble::as_tibble(dplyr::ungroup(control))
  all_features <- dplyr::bind_rows(case[features], control[features])
  if (anyNA(all_features)) {
    cli::cli_abort(
      "{.arg features} must not contain missing values in {.arg case} or
      {.arg control}."
    )
  }

  # `model.matrix()` cannot expand a category with a single level. It is the same
  # in every row, so it adds nothing to the distance.
  is_constant <- vapply(
    all_features,
    function(x) !is.numeric(x) && length(unique(x)) == 1,
    logical(1)
  )
  all_features[is_constant] <- 0

  # Expand both tables together, so that they get the same dummy variables
  all_matrix <- stats::model.matrix(~., data = all_features)
  all_matrix <- all_matrix[,
    colnames(all_matrix) != "(Intercept)",
    drop = FALSE
  ]

  if (n_cases == 0) {
    matches <- empty_neighbors()
  } else {
    matches <- find_matches(
      data = all_matrix[n_cases + seq_len(n_controls), , drop = FALSE],
      query = all_matrix[seq_len(n_cases), , drop = FALSE],
      k = as.integer(num_neighbors),
      ties = ties,
      replace = replace,
      ...
    )
  }
  names(matches) <- added

  dplyr::left_join(
    matches,
    dplyr::mutate(control, .control_id = dplyr::row_number()),
    by = ".control_id"
  )
}
