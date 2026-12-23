# Reference answer: consider every pair, closest first, in k rounds
greedy <- function(data, query, k, radius = Inf, self = FALSE) {
  d <- as.matrix(stats::dist(rbind(as.matrix(query), as.matrix(data))))
  n <- nrow(query)
  d <- unname(d[seq_len(n), n + seq_len(nrow(data)), drop = FALSE])
  if (self) {
    diag(d) <- Inf
  }
  d[d > radius] <- Inf
  out <- NULL
  for (round in seq_len(k)) {
    left <- d
    repeat {
      if (!any(is.finite(left))) {
        break
      }
      best <- which(left == min(left), arr.ind = TRUE)
      best <- best[order(best[, 1], best[, 2])[1], ]
      out <- rbind(
        out,
        data.frame(
          .query_id = best[[1]],
          .neighbor = round,
          .data_id = best[[2]],
          .distance = left[best[[1]], best[[2]]]
        )
      )
      left[best[[1]], ] <- Inf
      left[, best[[2]]] <- Inf
      d[, best[[2]]] <- Inf
    }
  }
  out <- out[order(out$.query_id, out$.neighbor), ]
  rownames(out) <- NULL
  out
}

make_points <- function(n, seed, grid) {
  withr::with_seed(seed, {
    if (grid) {
      data.frame(
        a = sample(0:4, n, replace = TRUE),
        b = sample(0:4, n, replace = TRUE)
      )
    } else {
      data.frame(a = rnorm(n), b = rnorm(n))
    }
  })
}

test_that("matching without replacement agrees with a brute-force search", {
  for (grid in c(FALSE, TRUE)) {
    for (seed in 1:5) {
      data <- make_points(60, seed, grid)
      query <- make_points(15, seed + 100, grid)
      for (k in c(1, 3)) {
        res <- nn2_neighbors(data, query, k = k, replace = FALSE)
        expect_equal(as.data.frame(res), greedy(data, query, k))
        expect_false(anyDuplicated(res$.data_id) > 0)

        res <- nn2_neighbors(data, query, k = k, replace = FALSE, radius = 1.01)
        expect_equal(as.data.frame(res), greedy(data, query, k, radius = 1.01))
      }
    }
  }
})

test_that("a self search without replacement never matches a row to itself", {
  for (grid in c(FALSE, TRUE)) {
    data <- make_points(30, 7, grid)
    for (treetype in c("kd", "bd")) {
      suppressWarnings(
        res <- nn2_neighbors(data, k = 1, replace = FALSE, treetype = treetype)
      )
      expect_equal(as.data.frame(res), greedy(data, data, 1, self = TRUE))
    }
  }
})

test_that("a query whose match is taken gets the next nearest row", {
  cases <- data.frame(x = c(0, 1))
  controls <- data.frame(x = c(2, 10))
  expect_equal(nn2_neighbors(controls, cases, k = 1)$.data_id, c(1, 1))
  res <- nn2_neighbors(controls, cases, k = 1, replace = FALSE)
  expect_equal(res$.data_id, c(2, 1))
})

test_that("running out of rows gives a warning, but not with a radius", {
  cases <- data.frame(x = 1:4)
  controls <- data.frame(x = c(1.1, 2.2))
  expect_warning(
    res <- nn2_join(cases, controls, by = "x", replace = FALSE, type = "left"),
    "2 queries got fewer than 1 neighbor"
  )
  expect_equal(res$x.y, c(1.1, 2.2, NA, NA))
  expect_no_warning(
    nn2_neighbors(controls, cases, k = 1, radius = 1, replace = FALSE)
  )
  expect_no_warning(
    nn2_tibble(
      cases,
      controls,
      1,
      "x",
      replace = FALSE,
      searchtype = "radius",
      radius = 1
    )
  )
})

test_that("many identical rows can be matched", {
  same <- data.frame(x = rep(1, 500))
  res <- nn2_neighbors(same, same, k = 1, replace = FALSE)
  expect_equal(res$.data_id, 1:500)
})

test_that("every function takes replace", {
  cases <- data.frame(x = c(0, 1))
  controls <- data.frame(x = c(2, 10))
  res <- nn2_tibble(cases, controls, 1, "x", replace = FALSE)
  expect_equal(res$.control_id, c(2, 1))
  fit <- nn2_fit(controls, k = 1, replace = FALSE)
  expect_equal(tidy(fit, newdata = cases)$.data_id, c(2, 1))
  expect_error(nn2_fit(controls, replace = NA), "`replace`")
  expect_error(
    nn2_neighbors(controls, cases, k = 1, replace = FALSE, ties = "all"),
    "cannot be used"
  )
})
