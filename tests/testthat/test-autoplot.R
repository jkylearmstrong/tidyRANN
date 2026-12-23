skip_if_not_installed("ggplot2")

fit <- nn2_fit(iris, cols = -Species, k = 3)
new <- iris[c(1, 60, 120), ]

test_that("the matches plot joins each query to its neighbors", {
  p <- ggplot2::autoplot(fit, newdata = new)
  expect_s3_class(p, "ggplot")
  expect_equal(p$labels$x, "Sepal.Length")
  segments <- ggplot2::layer_data(p, 2)
  matches <- tidy(fit, newdata = new)
  expect_equal(segments$x, new$Sepal.Length[matches$.query_id])
  expect_equal(segments$xend, iris$Sepal.Length[matches$.data_id])

  p <- ggplot2::autoplot(fit, newdata = new, background = FALSE)
  expect_length(p$layers, 2)
  p <- ggplot2::autoplot(fit, vars = c("Petal.Width", "Petal.Length"))
  expect_equal(nrow(ggplot2::layer_data(p, 1)), 450)
  expect_equal(nrow(ggplot2::layer_data(p, 2)), 150)
})

test_that("the distance plot has a box for each neighbor", {
  p <- ggplot2::autoplot(fit, type = "distance")
  expect_equal(nrow(ggplot2::layer_data(p, 1)), 3)
})

test_that("unusable columns give a clear error", {
  one <- nn2_fit(iris, cols = c(Sepal.Length, Species), k = 1)
  expect_error(ggplot2::autoplot(one), "Two numeric columns")
  expect_error(ggplot2::autoplot(fit, vars = "Species"), "two column names")
  expect_error(
    ggplot2::autoplot(fit, vars = c("Species", "Sepal.Width")),
    "numeric columns"
  )
  expect_error(ggplot2::autoplot(fit, vars = c("a", "Sepal.Width")), "`a`")
})
