empty_neighbors <- function() {
  tibble::tibble(
    .query_id = integer(),
    .neighbor = integer(),
    .data_id = integer(),
    .distance = double()
  )
}

is_number <- function(x) {
  is.numeric(x) && length(x) == 1 && is.finite(x)
}

check_flag <- function(x, arg, call = rlang::caller_env()) {
  if (!rlang::is_bool(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be {.code TRUE} or {.code FALSE}.",
      call = call
    )
  }
}

check_data_frame <- function(x, arg, call = rlang::caller_env()) {
  if (!is.data.frame(x)) {
    cli::cli_abort("{.arg {arg}} must be a data frame.", call = call)
  }
}

check_columns <- function(x, cols, arg, call = rlang::caller_env()) {
  missing <- setdiff(cols, names(x))
  if (length(missing) > 0) {
    cli::cli_abort(
      "{.arg {arg}} is missing these columns: {.var {missing}}.",
      call = call
    )
  }
}
