# Call `RANN::nn2()`, resolve ties as the user asked, and return a tibble like
# `tidy_nn2()`. `self` gives the row of `data` that each query must not be
# matched to, or `NA`.
run_nn2 <- function(
  data,
  query,
  k,
  ties,
  self = NULL,
  treetype = "kd",
  ...,
  call = rlang::caller_env()
) {
  search <- function(data, query, k) {
    tidy_nn2(
      RANN::nn2(data = data, query = query, k = k, treetype = treetype, ...)
    )
  }

  groups <- NULL
  if (ties != "any" || startsWith("bd", treetype[1])) {
    groups <- find_duplicates(data)
  }
  # A bd tree cannot be built on duplicated points. ANN subdivides until each
  # leaf holds one point, but identical points can never be separated, so it
  # recurses until the C stack overflows and R ends. Only distinct points can be
  # searched, and "first" is as good a choice as any.
  if (ties == "any" && any(groups$size > 1)) {
    ties <- "first"
  }

  if (ties == "any") {
    return(search_any(data, query, k, self, search))
  }

  found <- search_distinct(data, query, k, groups, ties, self, search)
  if (nrow(found) == 0) {
    return(empty_neighbors())
  }
  out <- expand_groups(found, groups, k, ties, self)
  if (ties == "error") {
    check_ties(out, k, call)
  }
  if (ties %in% c("first", "distinct")) {
    out <- out[out$.neighbor <= k, ]
  }
  out
}

# Leave ties to `RANN::nn2()`
search_any <- function(data, query, k, self, search) {
  # One extra slot, because a point is normally its own nearest neighbor
  n_search <- min(k + !is.null(self), nrow(data))
  out <- search(data, query, n_search)
  if (!is.null(self)) {
    out <- out[!is_self(out, self), ]
    out$.neighbor <- sequence(rle(out$.query_id)$lengths)
    out <- out[out$.neighbor <= k, ]
  }
  out
}

# Stop if a tie gave any query more than k neighbors
check_ties <- function(matches, k, call) {
  n_tied <- length(unique(matches$.query_id[matches$.neighbor > k]))
  if (n_tied > 0) {
    cli::cli_abort(
      c(
        "{n_tied} quer{?y has/ies have} more than {k} neighbor{?s}, because of
        ties.",
        i = "Choose another value of {.arg ties} to say which ones to keep."
      ),
      call = call
    )
  }
}

# Group the identical rows of a matrix. The rows in group i are `size[i]`
# elements of `rows` from `start[i]`, in increasing order. `id` is the group of
# each row.
find_duplicates <- function(x) {
  columns <- lapply(seq_len(ncol(x)), function(j) x[, j])
  rows <- do.call(order, c(columns, method = "radix"))
  n <- length(rows)
  is_new <- c(TRUE, logical(n - 1))
  for (column in columns) {
    sorted <- column[rows]
    is_new[-1] <- is_new[-1] | sorted[-1] != sorted[-n]
  }
  start <- which(is_new)
  id <- integer(n)
  id[rows] <- cumsum(is_new)
  list(rows = rows, start = start, size = diff(c(start, n + 1L)), id = id)
}

# Find the nearest groups of identical rows that supply at least k neighbors,
# with every group tied for the last place. `.data_id` is a group in the result.
search_distinct <- function(
  data,
  query,
  k,
  groups,
  ties,
  self,
  search
) {
  distinct <- data[groups$rows[groups$start], , drop = FALSE]
  n_distinct <- nrow(distinct)
  # One slot more than needed, to see if there is a tie for the last place
  n_search <- min(k + !is.null(self) + 1, n_distinct)
  todo <- seq_len(nrow(query))
  results <- list()

  while (length(todo) > 0) {
    found <- search(distinct, query[todo, , drop = FALSE], n_search)
    if (nrow(found) == 0) {
      break
    }
    index <- found$.query_id
    found$.query_id <- todo[index]
    # A full set of slots may have cut a tie short
    is_full <- tabulate(index, length(todo)) == n_search &
      n_search < n_distinct

    # Neighbors that each group supplies
    size <- groups$size[found$.data_id]
    if (!is.null(self)) {
      size <- size - is_self(found, groups$id[self])
    }
    if (ties == "distinct") {
      size <- pmin(size, 1)
    }

    before <- count_before(index, found$.distance, size)
    found$size <- size
    found$before <- before
    # The last group is past the k-th neighbor once k others come before it
    is_last <- !duplicated(index, fromLast = TRUE)
    is_cut <- logical(length(todo))
    is_cut[index[is_last & before < k]] <- TRUE
    is_cut <- is_cut & is_full

    keep <- before < k & size > 0 & !is_cut[index]
    results <- c(results, list(found[keep, ]))
    todo <- todo[is_cut]
    n_search <- min(2 * n_search, n_distinct)
  }
  dplyr::bind_rows(empty_neighbors(), results)
}

# Count the neighbors that each query has in the groups closer than each group.
# `index` is the query of each group, and groups are sorted by distance within
# a query.
count_before <- function(index, distance, size) {
  before <- cumsum(as.double(size)) - size
  before <- before - before[match(index, index)]
  # Tied groups all start from the first of them
  is_tied <- c(FALSE, diff(index) == 0 & diff(distance) == 0)
  before[cummax(ifelse(is_tied, 0L, seq_along(is_tied)))]
}

# Replace matches to groups by matches to their rows, with ties in row order
expand_groups <- function(found, groups, k, ties, self) {
  size <- groups$size[found$.data_id]
  if (ties == "distinct") {
    size <- pmin(size, 1 + !is.null(self))
  } else if (ties == "first") {
    # Later rows of a large group can never be among the first k
    size <- pmin(size, k - found$before + !is.null(self))
  }

  match_id <- rep(seq_along(size), size)
  position <- groups$start[found$.data_id[match_id]] + sequence(size) - 1
  out <- tibble::tibble(
    .query_id = found$.query_id[match_id],
    .data_id = groups$rows[position],
    .distance = found$.distance[match_id]
  )
  if (!is.null(self)) {
    is_other <- !is_self(out, self)
    out <- out[is_other, ]
    match_id <- match_id[is_other]
  }
  if (ties == "distinct") {
    out <- out[!duplicated(match_id), ]
  }

  out <- out[order(out$.query_id, out$.distance, out$.data_id), ]
  tibble::add_column(
    out,
    .neighbor = sequence(rle(out$.query_id)$lengths),
    .after = ".query_id"
  )
}

is_self <- function(matches, self) {
  matches$.data_id == self[matches$.query_id] &
    !is.na(self[matches$.query_id])
}
