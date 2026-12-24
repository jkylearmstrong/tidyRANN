test_that("tidy() gives the same matches as nn2_neighbors()", {
  fit <- nn2_fit(iris, cols = -Species, k = 3, scale = TRUE)
  expect_identical(
    tidy(fit),
    nn2_neighbors(iris, cols = -Species, k = 3, scale = TRUE)
  )
  expect_identical(
    tidy(fit, newdata = iris[1:5, ]),
    nn2_neighbors(iris, iris[1:5, ], cols = -Species, k = 3, scale = TRUE)
  )
  approximate <- nn2_fit(iris, cols = -Species, k = 3, eps = 5)
  expect_identical(
    tidy(approximate),
    nn2_neighbors(iris, cols = -Species, k = 3, eps = 5)
  )
  with_self <- nn2_fit(iris, cols = -Species, k = 1, exclude_self = FALSE)
  expect_equal(
    max(tidy(with_self)$.distance),
    0,
    tolerance = testthat_tolerance()
  )
})

test_that("augment() keeps every row in order and summarizes its neighbors", {
  fit <- nn2_fit(iris, cols = -Species, k = 4)
  res <- augment(fit)
  expect_identical(as.data.frame(res[names(iris)]), iris)
  matches <- tidy(fit)
  expect_identical(res$.n_neighbors, rep(4L, 150))
  expect_identical(res$.nearest_id, matches$.data_id[matches$.neighbor == 1])
  expect_equal(
    res$.nearest_distance,
    matches$.distance[matches$.neighbor == 1],
    tolerance = testthat_tolerance()
  )
  expect_equal(
    res$.mean_distance,
    as.vector(tapply(matches$.distance, matches$.query_id, mean)),
    tolerance = testthat_tolerance()
  )
})

test_that("augment() keeps rows that have no neighbor", {
  fit <- nn2_fit(data.frame(x = c(1, 2, 4)), k = 3, radius = 1.5)
  new <- data.frame(id = c("far", "near", "far"), x = c(50, 1.5, 90))
  res <- augment(fit, newdata = new)
  expect_identical(res$id, new$id)
  expect_identical(res$.n_neighbors, c(0L, 2L, 0L))
  expect_equal(
    res$.nearest_distance,
    c(NA, 0.5, NA),
    tolerance = testthat_tolerance()
  )
  expect_equal(
    res$.mean_distance,
    c(NA, 0.5, NA),
    tolerance = testthat_tolerance()
  )

  none <- augment(fit, newdata = new[c(1, 3), ])
  expect_identical(none$.nearest_id, c(NA_integer_, NA_integer_))
  empty <- augment(fit, newdata = new[0, ])
  expect_identical(nrow(empty), 0L)
  expect_named(empty, names(res))
})

test_that("glance() returns one row", {
  fit <- nn2_fit(data.frame(x = c(1, 2, 4)))
  expect_equal(
    glance(fit),
    tibble::tibble(
      nobs = 3L,
      n_features = 1L,
      k = 2L,
      radius = NA_real_,
      scale = FALSE,
      mean_nearest_distance = 4 / 3,
      max_nearest_distance = 2
    ),
    tolerance = testthat_tolerance()
  )
  none <- glance(nn2_fit(data.frame(x = c(1, 5)), k = 1, radius = 1))
  expect_identical(none$radius, 1)
  expect_identical(none$mean_nearest_distance, NA_real_)
})

test_that("nn2_fit() and its methods reject bad input", {
  expect_error(nn2_fit(1:3), "data frame")
  expect_error(nn2_fit(iris, cols = starts_with("z")), "at least one")
  fit <- nn2_fit(iris, cols = -Species, k = 1)
  expect_error(tidy(fit, newdata = data.frame(a = 1)), "missing these columns")
  expect_error(augment(fit, newdata = 1), "`newdata` must be a data frame")
  expect_error(
    augment(fit, new_data = iris),
    class = "rlib_error_dots_nonempty"
  )
  expect_error(augment(fit, newdata = augment(fit)), "already has")
  again <- nn2_fit(augment(fit), cols = 1:4, k = 1)
  expect_error(augment(again), "`data` already has")
})

test_that("printing shows the settings", {
  expect_output(
    print(nn2_fit(iris, cols = 1:2, k = 5, radius = 2)),
    "Rows: +150.*Sepal.Length, Sepal.Width.*k: +5.*Radius: +2.*Scaled: +no"
  )
  expect_output(
    print(nn2_fit(iris, cols = 1:2, scale = TRUE)),
    "k: +default.*Scaled: +yes"
  )
})

test_that("a bad k or radius is reported when the search is set up", {
  expect_error(nn2_fit(iris, k = 0), "`k`")
  expect_error(nn2_fit(iris, radius = -1), "`radius`")
})
