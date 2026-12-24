shops <- data.frame(
  shop = c("A", "B", "C"),
  east = c(0, 5, 9),
  north = c(0, 5, 1)
)
homes <- data.frame(home = 1:3, east = c(1, 6, 30), north = c(1, 4, 30))

test_that("each row of x is joined to its nearest rows of y", {
  res <- nn2_join(homes, shops, by = c("east", "north"), k = 2)
  expect_named(
    res,
    c(
      "home",
      "east.x",
      "north.x",
      "shop",
      "east.y",
      "north.y",
      ".neighbor",
      ".distance"
    )
  )
  expect_identical(res$home, c(1L, 1L, 2L, 2L, 3L, 3L))
  expect_identical(res$shop, c("A", "B", "B", "C", "B", "C"))
  expect_equal(
    res$.distance,
    sqrt((res$east.x - res$east.y)^2 + (res$north.x - res$north.y)^2),
    tolerance = testthat_tolerance()
  )
})

test_that("type decides what happens to rows without a neighbor", {
  inner <- nn2_join(homes, shops, by = c("east", "north"), k = 3, radius = 2)
  expect_identical(inner$home, 1:2)
  left <- nn2_join(
    homes,
    shops,
    by = c("east", "north"),
    k = 3,
    radius = 2,
    type = "left"
  )
  expect_identical(left$home, 1:3)
  expect_identical(left$shop, c("A", "B", NA))
  expect_identical(is.na(left$.distance), c(FALSE, FALSE, TRUE))
})

test_that("by can pair columns with different names", {
  places <- stats::setNames(shops, c("shop", "e", "n"))
  res <- nn2_join(homes, places, by = c("east" = "e", "north" = "n"))
  expect_identical(res$shop, c("A", "B", "B"))
  expect_named(
    res,
    c("home", "east", "north", "shop", "e", "n", ".neighbor", ".distance")
  )
  # Named and unnamed entries can be mixed
  names(places)[3] <- "north"
  expect_identical(
    nn2_join(homes, places, by = c("east" = "e", "north"))$shop,
    res$shop
  )
})

test_that("one y column can be compared with two x columns", {
  x <- data.frame(a = 1, b = 2)
  y <- data.frame(v = c(1, 2, 9))
  expect_equal(
    nn2_join(x, y, by = c(a = "v", b = "v"))$.distance,
    1,
    tolerance = testthat_tolerance()
  )
  # and one x column with two y columns
  y <- data.frame(u = c(1, 1), v = c(5, 1))
  by <- stats::setNames(c("u", "v"), c("a", "a"))
  res <- nn2_join(x, y, by = by, k = 2)
  expect_equal(res$.distance, c(0, 4), tolerance = testthat_tolerance())
})

test_that("grouped input and empty input work", {
  res <- nn2_join(
    dplyr::group_by(homes, home),
    dplyr::group_by(shops, shop),
    by = c("east", "north")
  )
  expect_false(dplyr::is_grouped_df(res))
  expect_identical(res, nn2_join(homes, shops, by = c("east", "north")))
  for (type in c("inner", "left")) {
    empty <- nn2_join(homes[0, ], shops, by = c("east", "north"), type = type)
    expect_identical(nrow(empty), 0L)
    expect_named(empty, names(res))
  }
})

test_that("bad arguments give a clear error", {
  expect_error(nn2_join(homes, shops), "`by`")
  expect_error(nn2_join(homes, shops, by = "up"), "`up`")
  expect_error(
    nn2_join(homes, shops, by = "east", suffix = c("", "")),
    "duplicated"
  )
  expect_error(nn2_join(homes, shops, by = "east", suffix = ".x"), "length 2")
  expect_error(nn2_join(homes, shops, by = "east", k = 4), "only 3 rows")
  taken <- dplyr::mutate(homes, .distance = 1)
  expect_error(nn2_join(taken, shops, by = "east"), "`.distance`")
})

test_that("by cannot repeat a pair of columns", {
  x <- data.frame(a = 1, b = 2)
  expect_error(nn2_join(x, x, by = c("a", "a")), "must not repeat")
  # Two columns of x can be compared with the same column of y
  res <- nn2_join(x, data.frame(z = 1:3), by = c(a = "z", b = "z"))
  expect_identical(res$z, 1L)
})
