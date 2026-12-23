#' Turn raw `RANN::nn2()` output into a tibble
#'
#' [RANN::nn2()] returns a list of two matrices, with one row per query point
#' and one column per neighbor. `tidy_nn2()` reshapes them into a single long
#' tibble with one row per query-neighbor pair.
#'
#' In a radius search, `RANN::nn2()` pads the slots it could not fill with index
#' `0` and a very large distance. These are not neighbors, so they are dropped.
#'
#' @param x A list returned by [RANN::nn2()], with elements `nn.idx` and
#'   `nn.dists`.
#' @return A tibble, ordered by query and then by neighbor, with columns:
#'   * `.query_id`: row number in the `query` table.
#'   * `.neighbor`: rank of the neighbor, where 1 is the nearest.
#'   * `.data_id`: row number in the `data` table.
#'   * `.distance`: Euclidean distance between the two points.
#' @seealso [nn2_neighbors()] to search data frames directly.
#' @export
#' @examples
#' x <- as.matrix(iris[1:4])
#' tidy_nn2(RANN::nn2(x, k = 3))
tidy_nn2 <- function(x) {
  if (
    !is.list(x) ||
      !is.matrix(x$nn.idx) ||
      !is.matrix(x$nn.dists) ||
      !identical(dim(x$nn.idx), dim(x$nn.dists))
  ) {
    cli::cli_abort("{.arg x} must be the list returned by {.fn RANN::nn2}.")
  }

  n_query <- nrow(x$nn.idx)
  k <- ncol(x$nn.idx)

  # Transpose so that unrolling the matrices walks along each query's neighbors
  out <- tibble::tibble(
    .query_id = rep(seq_len(n_query), each = k),
    .neighbor = rep(seq_len(k), times = n_query),
    .data_id = as.integer(t(x$nn.idx)),
    .distance = as.double(t(x$nn.dists))
  )
  out[out$.data_id > 0L, ]
}
