cases <- data.frame(id = c("x", "y", "z"), age = c(34, 61, 200), sex = "f")
controls <- data.frame(
  id = 1:4,
  age = c(30, 36, 60, 65),
  sex = factor(c("f", "f", "m", "f")),
  site = c("A", "B", "C", "D")
)
fit <- nn2_fit(controls, cols = c(age, sex), k = 2, radius = 10)

test_that("the wide layout pairs up the values of each match", {
  res <- match_table(fit, newdata = cases)
  expect_named(
    res,
    c(
      ".query_id",
      ".neighbor",
      ".data_id",
      ".distance",
      "age_query",
      "age_neighbor",
      "sex_query",
      "sex_neighbor",
      "id_query",
      "id_neighbor",
      "site_neighbor"
    )
  )
  expect_equal(res$id_query, c("x", "x", "y", "y", "z"))
  expect_equal(res$site_neighbor, c("B", "A", "C", "D", NA))
  expect_equal(res$age_neighbor, c(36, 30, 60, 65, NA))
})

test_that("the long layout puts neighbors under their query", {
  res <- match_table(fit, newdata = cases, layout = "long")
  expect_equal(res$.query_id, c(1, 1, 1, 2, 2, 2, 3))
  expect_equal(res$.neighbor, c(0, 1, 2, 0, 1, 2, 0))
  expect_equal(res$age, c(34, 36, 30, 61, 60, 65, 200))
  expect_equal(res$id, c("x", "2", "1", "y", "3", "4", "z"))
  expect_equal(is.na(res$.distance), res$.role == "query")
})

test_that("a self search and an empty newdata work", {
  self <- nn2_fit(controls, cols = age, k = 1)
  expect_equal(match_table(self)$id_neighbor, c(2, 1, 4, 3))
  expect_equal(nrow(match_table(self, layout = "long")), 8)
  for (layout in c("wide", "long")) {
    empty <- match_table(fit, newdata = cases[0, ], layout = layout)
    expect_equal(nrow(empty), 0)
  }
  expect_error(match_table(cases), "nn2_fit")
})

test_that("the long layout refuses columns that it would overwrite", {
  clash <- data.frame(x = 1:3, .distance = 1)
  fit <- nn2_fit(clash, cols = x, k = 1)
  expect_error(match_table(fit, layout = "long"), "`.distance`", fixed = TRUE)
  expect_no_message(match_table(fit))
})
