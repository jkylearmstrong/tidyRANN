# Reference answer that does not use RANN: distances from every pair of rows
brute_force <- function(data, query, k) {
  data <- as.matrix(data)
  query <- as.matrix(query)
  do.call(rbind, lapply(seq_len(nrow(query)), function(i) {
    d <- sqrt(colSums((t(data) - query[i, ])^2))
    nearest <- order(d)[seq_len(k)]
    data.frame(.query_id = i, .neighbor = seq_len(k), .data_id = nearest,
               .distance = d[nearest])
  }))
}

random_points <- function(n, seed) {
  withr::with_seed(seed, data.frame(a = rnorm(n), b = rnorm(n), c = rnorm(n)))
}

test_that("tidy_nn2() keeps queries, ranks and distances aligned", {
  raw <- list(
    nn.idx = matrix(c(5L, 7L, 6L, 0L), nrow = 2),
    nn.dists = matrix(c(0.1, 0.3, 0.2, 1.34e154), nrow = 2)
  )
  expect_equal(
    tidy_nn2(raw),
    tibble::tibble(.query_id = c(1L, 1L, 2L), .neighbor = c(1L, 2L, 1L),
                   .data_id = c(5L, 6L, 7L), .distance = c(0.1, 0.2, 0.3))
  )
  expect_error(tidy_nn2(list(a = 1)), "RANN::nn2")
  expect_error(tidy_nn2(1), "RANN::nn2")
})

test_that("nn2_neighbors() agrees with a brute-force search", {
  data <- random_points(200, 1)
  query <- random_points(30, 2)
  expect_equal(as.data.frame(nn2_neighbors(data, query, k = 5)),
               brute_force(data, query, 5))
})

test_that("a self search leaves out each row, even among duplicates", {
  data <- random_points(100, 3)
  res <- nn2_neighbors(data, k = 4)
  expected <- subset(brute_force(data, data, 5), .neighbor > 1)
  expect_equal(res$.data_id, expected$.data_id)
  expect_equal(res$.neighbor, rep(1:4, 100))

  same <- data.frame(x = rep(1, 6))
  res <- nn2_neighbors(same, k = 2)
  expect_equal(res$.query_id, rep(1:6, each = 2))
  expect_equal(res$.neighbor, rep(1:2, 6))
  expect_true(all(res$.data_id != res$.query_id))

  with_self <- nn2_neighbors(data, k = 1, exclude_self = FALSE)
  expect_equal(with_self$.data_id, 1:100)
})

test_that("identical rows in a separate query are not excluded", {
  data <- data.frame(x = 1:3)
  expect_equal(nn2_neighbors(data, data, k = 1)$.distance, c(0, 0, 0))
})

test_that("a radius search returns every neighbour within the radius", {
  data <- data.frame(x = 1:20)
  res <- nn2_neighbors(data, data.frame(x = c(5, 100)), k = 20, radius = 2.5)
  expect_setequal(res$.data_id, 3:7)
  expect_equal(unique(res$.query_id), 1L)

  self <- nn2_neighbors(data.frame(x = c(1, 2, 50)), k = 2, radius = 1.5)
  expect_equal(self$.query_id, 1:2)
  expect_equal(self$.data_id, 2:1)
})

test_that("only the default k warns that a radius search may be cut short", {
  data <- data.frame(x = seq(0, 1, length.out = 50))
  query <- data.frame(x = 0.5)
  expect_warning(nn2_neighbors(data, query, radius = 1), "default limit")
  expect_no_warning(nn2_neighbors(data, query, k = 10, radius = 1))
  expect_no_warning(nn2_neighbors(data, query, radius = 0.05))
})

test_that("cols uses tidy-select and columns are matched by name", {
  data <- data.frame(id = 1:3, a = c(0, 10, 20), b = c(20, 10, 0))
  query <- data.frame(b = 0, a = 20)
  expect_equal(nn2_neighbors(data, query, cols = -id, k = 1)$.data_id, 3L)
  expect_error(nn2_neighbors(data, query, k = 1), "`id`")
  expect_error(nn2_neighbors(data, cols = starts_with("z")), "at least one")
})

test_that("scale standardises with the statistics of data", {
  data <- random_points(100, 4)
  data$b <- data$b * 1000
  query <- random_points(10, 5)
  m <- scale(data)
  q <- scale(query, attr(m, "scaled:center"), attr(m, "scaled:scale"))
  res <- nn2_neighbors(data, query, k = 3, scale = TRUE)
  expect_equal(as.data.frame(res), brute_force(m, q, 3))

  constant <- data.frame(x = 1:3, y = 7)
  expect_equal(nn2_neighbors(constant, k = 1, scale = TRUE)$.distance, c(1, 1, 1))
})

test_that("any two different categories are 1 apart", {
  data <- data.frame(g = factor(c("a", "b", "c")))
  res <- nn2_neighbors(data, k = 2)
  expect_equal(res$.distance, rep(1, 6))
  # Factors and strings mix, and levels missing from one table are fine
  res <- nn2_neighbors(data, data.frame(g = c("c", "z")), k = 1)
  expect_equal(res$.data_id[1], 3L)
  expect_equal(res$.distance, c(0, 1))
})

test_that("extra arguments reach RANN", {
  data <- random_points(200, 6)
  expect_equal(nn2_neighbors(data, k = 3, treetype = "bd", searchtype = "priority"),
               nn2_neighbors(data, k = 3))
  expect_error(nn2_neighbors(data, k = 3, nonsense = 1), "unused argument")
})

test_that("unusable input gives a clear error", {
  data <- data.frame(x = c(1, 2, 3))
  expect_error(nn2_neighbors(1:3), "data frame")
  expect_error(nn2_neighbors(data.frame(x = c(1, NA))), "missing or infinite")
  expect_error(nn2_neighbors(data, data.frame(x = Inf)), "missing or infinite")
  expect_error(nn2_neighbors(data, data.frame(x = "a")), "categorical")
  expect_error(nn2_neighbors(data.frame(x = Sys.Date() + 1:2)), "must be numeric")
  expect_error(nn2_neighbors(data, k = 3), "only 2 rows")
  expect_error(nn2_neighbors(data, k = 1.5), "whole number")
  expect_error(nn2_neighbors(data, radius = -1), "positive number")
  expect_error(nn2_neighbors(data[1, , drop = FALSE]), "no rows")
  expect_error(nn2_neighbors(data, scale = NA), "TRUE")
})

test_that("an empty query gives an empty result of the same shape", {
  data <- data.frame(x = 1:3)
  empty <- nn2_neighbors(data, data[0, , drop = FALSE], k = 1)
  expect_identical(empty, nn2_neighbors(data, data, k = 1)[0, ])
})

test_that("a bd tree on duplicated points is an error, not a crash", {
  data <- data.frame(x = c(1, 1, 2))
  for (treetype in c("bd", "b")) {
    expect_error(nn2_neighbors(data, k = 1, treetype = treetype), "duplicated points")
    expect_error(nn2_tibble(data, data, 1, "x", treetype = treetype), "duplicated points")
  }
  expect_error(nn2_join(data, data, by = "x", treetype = "bd"), "duplicated points")
  # Duplicates in the query alone are safe
  expect_equal(nn2_neighbors(data[2:3, , drop = FALSE], data, k = 1, treetype = "bd")$.data_id,
               c(1L, 1L, 2L))
})
