# Reference answer that does not use RANN
reference <- function(data, query, k, ties, self = FALSE) {
  data <- as.matrix(data)
  query <- as.matrix(query)
  key <- match(
    apply(data, 1, paste, collapse = " "),
    unique(apply(data, 1, paste, collapse = " "))
  )
  rows <- lapply(seq_len(nrow(query)), function(i) {
    d <- sqrt(colSums((t(data) - query[i, ])^2))
    nearest <- order(d)
    if (self) {
      nearest <- setdiff(nearest, i)
    }
    if (ties == "distinct") {
      nearest <- nearest[!duplicated(key[nearest])]
    }
    if (ties == "all") {
      nearest <- nearest[d[nearest] <= d[nearest[k]]]
    } else {
      nearest <- nearest[seq_len(min(k, length(nearest)))]
    }
    data.frame(
      .query_id = i,
      .neighbor = seq_along(nearest),
      .data_id = nearest,
      .distance = d[nearest]
    )
  })
  do.call(rbind, rows)
}

# Small integer coordinates give many duplicates, and many ties between points
# that differ
grid_points <- withr::with_seed(
  1,
  data.frame(
    a = sample(0:6, 150, replace = TRUE),
    b = sample(0:6, 150, replace = TRUE)
  )
)
grid_queries <- data.frame(a = c(0, 3, 6, 20), b = c(0, 3, 5, 20))

test_that("each choice of ties agrees with a brute-force search", {
  for (ties in c("first", "all", "distinct")) {
    for (treetype in c("kd", "bd")) {
      for (k in c(1, 2, 9, 40, 149)) {
        res <- nn2_neighbors(
          grid_points,
          grid_queries,
          k = k,
          ties = ties,
          treetype = treetype
        )
        expect_equal(
          as.data.frame(res),
          reference(grid_points, grid_queries, k, ties),
          tolerance = testthat_tolerance()
        )

        res <- nn2_neighbors(
          grid_points,
          k = k,
          ties = ties,
          treetype = treetype
        )
        expect_equal(
          as.data.frame(res),
          reference(grid_points, grid_points, k, ties, self = TRUE),
          tolerance = testthat_tolerance()
        )
      }
    }
  }
})

test_that("ties = 'any' gives the distances that RANN gives", {
  any <- nn2_neighbors(grid_points, k = 9, ties = "any")
  first <- nn2_neighbors(grid_points, k = 9)
  expect_equal(any$.distance, first$.distance, tolerance = testthat_tolerance())
  expect_true(all(any$.data_id != any$.query_id))
  # A bd tree cannot leave it to RANN
  bd <- nn2_neighbors(grid_points, k = 9, ties = "any", treetype = "bd")
  expect_equal(bd, first, tolerance = testthat_tolerance())
})

test_that("ties = 'error' only stops if a tie does not fit", {
  data <- data.frame(x = c(1, 1, 1, 5))
  query <- data.frame(x = c(1, 5))
  expect_error(
    nn2_neighbors(data, query, k = 2, ties = "error"),
    "2 queries have more than 2 neighbors"
  )
  expect_error(
    nn2_neighbors(data, query, k = 1, ties = "error"),
    "1 query has more than 1 neighbor,"
  )
  expect_identical(
    nn2_neighbors(data, query[1, , drop = FALSE], k = 3, ties = "error"),
    nn2_neighbors(data, query[1, , drop = FALSE], k = 3)
  )
  expect_error(nn2_neighbors(data, ties = "none"), "must be one of")
})

test_that("every function takes ties", {
  data <- data.frame(x = c(1, 1, 1, 5))
  query <- data.frame(x = 1)
  expect_identical(
    nrow(nn2_join(query, data, by = "x", k = 1, ties = "all")),
    3L
  )
  fit <- nn2_fit(data, k = 1, ties = "all")
  expect_identical(augment(fit)$.n_neighbors, c(2L, 2L, 2L, 3L))
  res <- nn2_tibble(query, data, 2, "x", ties = "distinct")
  expect_identical(res$.control_id, c(1L, 4L))
})

test_that("a radius search includes every duplicate within the radius", {
  data <- data.frame(x = c(5, 1, 5, 9, 1, 5))
  query <- data.frame(x = c(1.5, 100, 5))
  for (treetype in c("kd", "bd")) {
    res <- nn2_neighbors(data, query, k = 6, radius = 1, treetype = treetype)
    expect_identical(res$.query_id, c(1L, 1L, 3L, 3L, 3L))
    expect_identical(res$.data_id, c(2L, 5L, 1L, 3L, 6L))
    expect_identical(res$.neighbor, c(1L, 2L, 1L, 2L, 3L))
    none <- nn2_neighbors(data, query[2, , drop = FALSE], k = 6, radius = 1)
    expect_identical(nrow(none), 0L)
  }
})

test_that("a table of identical rows can be searched", {
  data <- data.frame(x = rep(1, 5), g = "a")
  res <- nn2_neighbors(data, k = 2, treetype = "bd")
  expect_identical(res$.data_id, c(2L, 3L, 1L, 3L, 1L, 2L, 1L, 2L, 1L, 2L))
})

test_that("nn2_tibble() works with a bd tree on duplicated controls", {
  res <- nn2_tibble(
    grid_queries,
    grid_points,
    5,
    c("a", "b"),
    treetype = "bd"
  )
  expected <- reference(grid_points, grid_queries, 5, "first")
  expect_identical(res$.control_id, expected$.data_id)
  expect_equal(
    res$.distance,
    expected$.distance,
    tolerance = testthat_tolerance()
  )
  expect_error(
    nn2_tibble(grid_queries, grid_queries, 5, "a"),
    "only has 4 rows"
  )
})
