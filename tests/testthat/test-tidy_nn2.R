test_that("tidy_nn2() keeps queries, ranks and distances aligned", {
  raw <- list(
    nn.idx = matrix(c(5L, 7L, 6L, 0L), nrow = 2),
    nn.dists = matrix(c(0.1, 0.3, 0.2, 1.34e154), nrow = 2)
  )
  expect_identical(
    tidy_nn2(raw),
    tibble::tibble(
      .query_id = c(1L, 1L, 2L),
      .neighbor = c(1L, 2L, 1L),
      .data_id = c(5L, 6L, 7L),
      .distance = c(0.1, 0.2, 0.3)
    )
  )
  expect_error(tidy_nn2(list(a = 1)), "RANN::nn2")
  expect_error(tidy_nn2(1), "RANN::nn2")
})
