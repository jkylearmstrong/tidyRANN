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

is_count <- function(x) {
  is_number(x) && x >= 1 && x == round(x)
}

check_radius <- function(x, call = rlang::caller_env()) {
  if (!is.null(x) && !(is_number(x) && x > 0)) {
    cli::cli_abort(
      "{.arg radius} must be a single positive number.",
      call = call
    )
  }
}

check_k <- function(x, call = rlang::caller_env()) {
  if (!is.null(x) && !is_count(x)) {
    cli::cli_abort(
      "{.arg k} must be a single positive whole number.",
      call = call
    )
  }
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

check_unique <- function(cols, arg, call = rlang::caller_env()) {
  repeated <- unique(cols[duplicated(cols)])
  if (length(repeated) > 0) {
    cli::cli_abort(
      "{.arg {arg}} names these columns more than once: {.var {repeated}}.",
      call = call
    )
  }
}

# Stop if a table already has columns that a function adds to its result
check_reserved <- function(x, added, fn, arg, call = rlang::caller_env()) {
  clash <- intersect(names(x), added)
  if (length(clash) > 0) {
    cli::cli_abort(
      c(
        "{.arg {arg}} already has columns that {.fn {fn}} adds:
        {.var {clash}}.",
        i = "Rename or remove them first."
      ),
      call = call
    )
  }
}
