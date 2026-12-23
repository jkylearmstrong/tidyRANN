# Match queries to rows of `data` so that no row is used twice.
#
# This is greedy matching in k rounds, so that every query gets its first
# neighbor before any gets a second. Within a round, the closest pair of a query
# and an unused row is matched first, then the next closest, and so on. Pairs at
# the same distance go in query order, and then in row order.
match_once <- function(data, query, k, self = NULL, ...) {
  unused <- rep(TRUE, nrow(data))
  # Queries that can still find an unused row
  open <- seq_len(nrow(query))
  results <- list()

  for (round in seq_len(k)) {
    todo <- open
    n_search <- 2
    while (length(todo) > 0 && any(unused)) {
      rows <- which(unused)
      candidates <- run_nn2(
        data = data[rows, , drop = FALSE],
        query = query[todo, , drop = FALSE],
        k = min(n_search, length(rows)),
        ties = "first",
        self = if (!is.null(self)) match(self[todo], rows),
        ...
      )
      has_candidate <- seq_along(todo) %in% candidates$.query_id
      # Rows never become free again, so these are finished for good
      open <- setdiff(open, todo[!has_candidate])

      pairs <- match_closest(candidates, length(todo), length(rows))
      results <- c(
        results,
        list(tibble::tibble(
          .query_id = todo[pairs$.query_id],
          .neighbor = rep(round, nrow(pairs)),
          .data_id = rows[pairs$.data_id],
          .distance = pairs$.distance
        ))
      )
      unused[rows[pairs$.data_id]] <- FALSE
      has_candidate[pairs$.query_id] <- FALSE
      todo <- todo[has_candidate]
      # Look further each time, within reason for the number of queries
      n_search <- min(2 * n_search, max(2, 1e6 %/% max(length(todo), 1)))
    }
  }

  out <- dplyr::bind_rows(empty_neighbors(), results)
  out[order(out$.query_id, out$.neighbor), ]
}

# Accept candidate pairs from the closest up. Stop at the first query that has
# used up its candidates, because its next one is not known and could be closer
# than the pairs that remain. At least one pair is always accepted.
match_closest <- function(candidates, n_query, n_data) {
  candidates <- candidates[
    order(candidates$.distance, candidates$.query_id, candidates$.data_id),
  ]
  query_id <- candidates$.query_id
  data_id <- candidates$.data_id
  left <- tabulate(query_id, n_query)
  is_matched <- logical(n_query)
  is_used <- logical(n_data)
  accepted <- logical(length(query_id))

  for (i in seq_along(query_id)) {
    q <- query_id[i]
    if (is_matched[q]) {
      next
    }
    left[q] <- left[q] - 1L
    if (!is_used[data_id[i]]) {
      accepted[i] <- TRUE
      is_matched[q] <- TRUE
      is_used[data_id[i]] <- TRUE
    } else if (left[q] == 0) {
      break
    }
  }
  candidates[accepted, ]
}

# Search with or without replacement
find_matches <- function(
  data,
  query,
  k,
  ties,
  replace,
  self = NULL,
  ...,
  call = rlang::caller_env()
) {
  if (replace) {
    return(run_nn2(data, query, k, ties, self = self, ..., call = call))
  }
  if (!ties %in% c("first", "any")) {
    cli::cli_abort(
      c(
        "{.code ties = {.val {ties}}} cannot be used with
        {.code replace = FALSE}.",
        i = "Use {.val first}, so that each tied row is matched only once."
      ),
      call = call
    )
  }

  out <- match_once(data, query, k, self = self, ...)
  n_short <- sum(tabulate(out$.query_id, nrow(query)) < k)
  is_radius <- startsWith("radius", c(list(...)$searchtype, "standard")[1])
  if (n_short > 0 && !is_radius) {
    if (k == 1) {
      shortage <- "{n_short} quer{?y/ies} got no neighbor"
      hint <- "Use {.code replace = TRUE} to let queries share neighbors."
    } else {
      shortage <- "{n_short} quer{?y/ies} got fewer than {k} neighbors"
      hint <- "Use a smaller {.arg k}, or {.code replace = TRUE}."
    }
    cli::cli_warn(
      c(
        paste0(
          shortage,
          ", because there were not enough rows to use each one only once."
        ),
        i = hint
      ),
      call = call
    )
  }
  out
}
