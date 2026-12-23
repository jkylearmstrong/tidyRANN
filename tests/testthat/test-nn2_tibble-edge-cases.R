control <- data.frame(x = 1:4, g = c("a", "b", "c", "a"))

test_that("a radius search leaves out unfilled slots", {
  res <- nn2_tibble(data.frame(x = c(1, 50)), control, 3, "x",
                    searchtype = "radius", radius = 1.5)
  expect_equal(res$.case_id, c(1L, 1L))
  expect_equal(res$.control_id, 1:2)
  expect_equal(res$.distance, c(0, 1))
})

test_that("an empty case gives an empty result", {
  res <- nn2_tibble(control[0, ], control, 2, "x")
  expect_equal(nrow(res), 0)
  expect_named(res, c(".case_id", ".match_number", ".control_id", ".distance", "x", "g"))
})

test_that("missing values in features are reported", {
  bad <- data.frame(x = c(1, NA))
  expect_error(nn2_tibble(bad, control, 1, "x"), "missing values")
  expect_error(nn2_tibble(control, bad, 1, "x"), "missing values")
  # Missing values elsewhere do not matter
  control$note <- NA
  expect_equal(nrow(nn2_tibble(control, control, 1, "x")), 4)
})

test_that("categorical features still match", {
  res <- nn2_tibble(data.frame(x = 1, g = "c"), control, 1, c("x", "g"))
  expect_equal(res$.control_id, 1L)
  expect_equal(res$.distance, 1)
})

test_that("grouping does not change which controls are returned", {
  grouped <- dplyr::group_by(control, g)
  expect_equal(nn2_tibble(control, grouped, 2, "x"), nn2_tibble(control, control, 2, "x"))
})
