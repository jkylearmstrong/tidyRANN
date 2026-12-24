test_that("nn2_tibble works", {
  library('dplyr')
  library('tidyRANN')

  n_cases <- sample(3:7, size = 1, replace = FALSE)
  n_controls <- 10^(sample(5:7, size = 1, replace = FALSE))
  num_neighbors <- sample(3:5, size = 1, replace = FALSE)

  case_data <- data.frame(
    id = 1:n_cases,
    feature1 = runif(n_cases),
    feature2 = runif(n_cases),
    feature3 = rnorm(n_cases),
    feature4 = rnorm(n_cases, mean = 2, sd = 0.5),
    feature5 = runif(n_cases),
    feature6 = rpois(n_cases, lambda = 2)
  )

  # Create a specific case out of an old one
  the_one <- case_data %>%
    filter(id == 1) %>%
    mutate(feature1 = 0) %>%
    mutate(feature2 = 1) %>%
    mutate(feature3 = 0.5) %>%
    mutate(feature4 = 2 * pi) %>%
    mutate(feature5 = 0.75) %>%
    mutate(feature6 = 42)

  # Remove the old and put our specific case back in cases
  case_data <- case_data %>%
    filter(id != 1) %>%
    bind_rows(the_one) %>%
    arrange(id)

  # Generate some example control data
  control_data <- data.frame(
    id = 1:n_controls,
    feature1 = runif(n_controls),
    feature2 = runif(n_controls),
    feature3 = rnorm(n_controls),
    feature4 = rnorm(n_controls, mean = 2, sd = 0.5),
    feature5 = runif(n_controls),
    feature6 = rpois(n_controls, lambda = 2)
  )

  # Replace a control item with our specific case
  control_data <- control_data %>%
    filter(id != 1) %>%
    bind_rows(the_one) %>%
    arrange(id)

  # Find the nearest neighbors

  matched_controls <- nn2_tibble(
    case_data,
    control_data,
    num_neighbors = num_neighbors,
    features = c(
      "feature1",
      "feature2",
      "feature3",
      "feature4",
      "feature5",
      "feature6"
    )
  )

  expect_identical(nrow(matched_controls), num_neighbors * n_cases)
  exact_match <- matched_controls %>%
    filter(.case_id == 1 | .control_id == 1) %>%
    filter(.distance == 0) %>%
    select(all_of(colnames(the_one)))
  expect_identical(exact_match, tibble::as_tibble(the_one))
})

control <- data.frame(x = 1:4, g = c("a", "b", "c", "a"))

test_that("a radius search leaves out unfilled slots", {
  res <- nn2_tibble(
    data.frame(x = c(1, 50)),
    control,
    3,
    "x",
    searchtype = "radius",
    radius = 1.5
  )
  expect_identical(res$.case_id, c(1L, 1L))
  expect_identical(res$.control_id, 1:2)
  expect_equal(res$.distance, c(0, 1), tolerance = testthat_tolerance())
})

test_that("an empty case gives an empty result", {
  res <- nn2_tibble(control[0, ], control, 2, "x")
  expect_identical(nrow(res), 0L)
  expect_named(
    res,
    c(".case_id", ".match_number", ".control_id", ".distance", "x", "g")
  )
})

test_that("missing and infinite values in features are reported", {
  bad <- data.frame(x = c(1, NA))
  expect_error(nn2_tibble(bad, control, 1, "x"), "missing or infinite.*`x`")
  expect_error(nn2_tibble(control, bad, 1, "x"), "missing or infinite")
  bad$x[2] <- Inf
  expect_error(nn2_tibble(bad, control, 1, "x"), "missing or infinite")
  # Missing values elsewhere do not matter
  control$note <- NA
  expect_identical(nrow(nn2_tibble(control, control, 1, "x")), 4L)
})

test_that("categorical features still match", {
  res <- nn2_tibble(data.frame(x = 1, g = "c"), control, 1, c("x", "g"))
  expect_identical(res$.control_id, 1L)
  expect_equal(res$.distance, 1, tolerance = testthat_tolerance())
})

test_that("grouping does not change which controls are returned", {
  grouped <- dplyr::group_by(control, g)
  expect_identical(
    nn2_tibble(control, grouped, 2, "x"),
    nn2_tibble(control, control, 2, "x")
  )
})

test_that("bad arguments give a clear error", {
  expect_error(nn2_tibble(1, control, 1, "x"), "`case` must be a data frame")
  expect_error(nn2_tibble(control, control, 1), "`features`")
  expect_error(nn2_tibble(control, control, 1, "z"), "`z`")
  expect_error(nn2_tibble(control, control[0, ], 1, "x"), "at least one row")
  for (n in list(0, NA, 1:2, "1")) {
    expect_error(nn2_tibble(control, control, n, "x"), "whole number")
  }
  expect_error(nn2_tibble(control, control, 1, c("x", "x")), "more than once")
})

test_that("a feature with a single value has no effect", {
  cases <- data.frame(x = c(1, 4))
  expected <- nn2_tibble(cases, control, 2, "x")[1:4]
  for (value in list("F", factor("F"), factor("F", c("F", "M")), TRUE, 3)) {
    cases$same <- value
    control$same <- value
    res <- nn2_tibble(cases, control, 2, c("x", "same"))
    expect_identical(res[1:4], expected)
  }
  # Even if it is the only one
  res <- nn2_tibble(cases, control, 2, "same", ties = "first")
  expect_identical(res$.control_id, c(1L, 2L, 1L, 2L))
  expect_equal(res$.distance, numeric(4), tolerance = testthat_tolerance())
})

test_that("a level found in only one of the tables still counts", {
  res <- nn2_tibble(
    data.frame(sex = "F"),
    data.frame(sex = c("M", "M")),
    1,
    "sex"
  )
  expect_equal(res$.distance, 1, tolerance = testthat_tolerance())
})

test_that("distances do not depend on the contrasts option", {
  cases <- data.frame(g = "b")
  expected <- nn2_tibble(cases, control, 4, "g", ties = "first")
  rlang::local_options(contrasts = c("contr.sum", "contr.poly"))
  expect_identical(nn2_tibble(cases, control, 4, "g", ties = "first"), expected)
})

test_that("a category with a single value does not affect the matches", {
  case <- data.frame(x = c(1, 3), sex = "F", site = factor("A"))
  pool <- data.frame(x = 1:4, sex = "F", site = factor("A"))
  expect_identical(
    nn2_tibble(case, pool, 2, c("x", "sex", "site"), ties = "first"),
    nn2_tibble(case, pool, 2, "x", ties = "first")
  )
  # Every control is equally far when nothing varies
  res <- nn2_tibble(case, pool, 2, "sex", ties = "first")
  expect_identical(res$.control_id, c(1L, 2L, 1L, 2L))
  expect_equal(res$.distance, rep(0, 4), tolerance = testthat_tolerance())
})

test_that("columns of control that clash with the result are an error", {
  for (col in c(".case_id", ".match_number", ".control_id", ".distance")) {
    clash <- control
    clash[[col]] <- 1
    expect_error(nn2_tibble(control, clash, 1, "x"), col, fixed = TRUE)
  }
  # The columns of case are not returned, so they cannot clash
  case <- data.frame(x = 1, .distance = 5)
  expect_equal(
    nn2_tibble(case, control, 1, "x")$.distance,
    0,
    tolerance = testthat_tolerance()
  )
})

test_that("num_neighbors must be a whole number", {
  expect_error(nn2_tibble(control, control, 2.5, "x"), "whole number")
  expect_identical(nrow(nn2_tibble(control, control, 4, "x")), 16L)
  expect_error(nn2_tibble(control, control, 5, "x"), "only has 4 rows")
})
