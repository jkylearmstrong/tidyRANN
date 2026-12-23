# Convert two lists of columns, paired by position, into numeric matrices that
# RANN can search. Numeric and logical columns are used as they are. Factor and
# character columns get one indicator per level, scaled so that any two
# different levels are exactly 1 apart.
feature_matrices <- function(
  data,
  query,
  scale = FALSE,
  call = rlang::caller_env()
) {
  parts <- lapply(seq_along(data), function(i) {
    feature_columns(
      data[[i]],
      query[[i]],
      names(data)[i],
      scale = scale,
      call = call
    )
  })
  list(
    data = do.call(cbind, lapply(parts, `[[`, "data")),
    query = do.call(cbind, lapply(parts, `[[`, "query"))
  )
}

feature_columns <- function(data, query, name, scale, call) {
  data_type <- feature_type(data)
  query_type <- feature_type(query)

  if (is.na(data_type) || is.na(query_type)) {
    cli::cli_abort(
      "Column {.var {name}} must be numeric, logical, factor or character.",
      call = call
    )
  }
  if (data_type != query_type) {
    cli::cli_abort(
      "Column {.var {name}} is {data_type} in one table and {query_type} in the
      other.",
      call = call
    )
  }

  if (data_type == "categorical") {
    data <- as.character(data)
    query <- as.character(query)
    check_no_missing(!is.na(data), !is.na(query), name, call)
    levels <- unique(c(data, query))
    indicators <- function(x) outer(x, levels, "==") / sqrt(2)
    return(list(data = indicators(data), query = indicators(query)))
  }

  data <- as.double(data)
  query <- as.double(query)
  check_no_missing(is.finite(data), is.finite(query), name, call)

  if (scale) {
    center <- mean(data)
    spread <- stats::sd(data)
    # A constant column has no spread to scale by
    if (is.na(spread) || spread == 0) {
      spread <- 1
    }
    data <- (data - center) / spread
    query <- (query - center) / spread
  }
  list(data = matrix(data, ncol = 1), query = matrix(query, ncol = 1))
}

feature_type <- function(x) {
  if (!is.null(dim(x))) {
    NA_character_
  } else if (is.numeric(x) || is.logical(x)) {
    "numeric"
  } else if (is.factor(x) || is.character(x)) {
    "categorical"
  } else {
    NA_character_
  }
}

check_no_missing <- function(data_ok, query_ok, name, call) {
  if (!all(data_ok) || !all(query_ok)) {
    cli::cli_abort(
      c(
        "Column {.var {name}} contains missing or infinite values.",
        i = "Remove or impute them before searching for neighbors."
      ),
      call = call
    )
  }
}
