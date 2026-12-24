#' Plot the matches of a nearest neighbor search
#'
#' This needs the ggplot2 package. It runs the search set up by [nn2_fit()] and
#' returns a ggplot object, so you can add your own scales, labels and themes.
#'
#' @param object An object created by [nn2_fit()].
#' @inheritParams tidy.nn2_fit
#' @param type What to plot:
#'   * `"matches"`, the default, plots two columns against each other and joins
#'     each query to its neighbors with a line.
#'   * `"distance"` shows how the distance grows from the first neighbor to the
#'     last, which helps to choose `k` and `radius`.
#' @param vars Names of the two columns to plot when `type = "matches"`.
#'   Defaults to the first two numeric columns that were compared. If more
#'   columns were compared, rows can look closer or further apart than they are.
#' @param background If `TRUE`, also show the rows that were not matched when
#'   `type = "matches"`. Turn this off if the table is very large.
#' @return A ggplot object.
#' @seealso [match_table()] to see the matches as a table.
#' @exportS3Method ggplot2::autoplot
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#'
#' new <- data.frame(Sepal.Length = c(5, 6.2), Sepal.Width = c(3, 3.2))
#' fit <- nn2_fit(iris, cols = starts_with("Sepal"), k = 5)
#'
#' autoplot(fit, newdata = new)
#' autoplot(fit, type = "distance")
autoplot.nn2_fit <- function(
  object,
  newdata = NULL,
  type = c("matches", "distance"),
  vars = NULL,
  background = TRUE,
  ...
) {
  rlang::check_installed("ggplot2")
  rlang::check_dots_empty()
  type <- rlang::arg_match(type)
  check_flag(background, "background")

  matches <- tidy(object, newdata = newdata)
  if (type == "distance") {
    return(plot_distance(matches))
  }
  vars <- check_plot_vars(object, vars)
  query <- query_table(object, newdata)
  check_columns(query, vars, "newdata")
  plot_matches(
    matches,
    # A self search has a single set of points
    query = if (!is.null(newdata)) plot_points(query, vars),
    data = plot_points(object$data, vars),
    vars = vars,
    background = background
  )
}

# Two hues that stay apart for color-blind readers
query_color <- "#257de0"
neighbor_color <- "#f47230"

plot_matches <- function(matches, query, data, vars, background) {
  from <- if (is.null(query)) data else query
  lines <- tibble::tibble(
    x = from$x[matches$.query_id],
    y = from$y[matches$.query_id],
    xend = data$x[matches$.data_id],
    yend = data$y[matches$.data_id]
  )
  p <- ggplot2::ggplot(mapping = ggplot2::aes(.data$x, .data$y))
  is_matched <- seq_len(nrow(data)) %in% matches$.data_id
  if (!is.null(query) && background) {
    p <- p +
      ggplot2::geom_point(
        data = data[!is_matched, ],
        color = "grey80",
        size = 1.2
      )
  }
  p <- p +
    ggplot2::geom_segment(
      ggplot2::aes(xend = .data$xend, yend = .data$yend),
      data = lines,
      color = "grey50",
      linewidth = 0.4
    )

  p <- p +
    if (is.null(query)) {
      self_layer(data)
    } else {
      role_layers(query, data[is_matched, ])
    }
  p +
    ggplot2::labs(x = vars[1], y = vars[2]) +
    plot_theme()
}

# The points of a self search, where every row is both a query and a neighbor
self_layer <- function(data) {
  ggplot2::geom_point(
    data = data,
    shape = 21,
    size = 2.4,
    color = "white",
    fill = query_color
  )
}

# The points of a search with `newdata`, with queries and neighbors told apart
role_layers <- function(query, neighbors) {
  points <- dplyr::bind_rows(
    Neighbor = neighbors,
    Query = query,
    .id = "role"
  )
  points$role <- factor(points$role, c("Query", "Neighbor"))
  list(
    ggplot2::geom_point(
      ggplot2::aes(fill = .data$role, shape = .data$role),
      data = points,
      size = 3,
      color = "white"
    ),
    ggplot2::scale_fill_manual(
      name = NULL,
      values = c(Query = query_color, Neighbor = neighbor_color),
      drop = FALSE
    ),
    ggplot2::scale_shape_manual(
      name = NULL,
      values = c(Query = 24, Neighbor = 21),
      drop = FALSE
    )
  )
}

plot_distance <- function(matches) {
  ggplot2::ggplot(
    matches,
    ggplot2::aes(
      factor(.data$.neighbor, sort(unique(.data$.neighbor))),
      .data$.distance
    )
  ) +
    ggplot2::geom_boxplot(
      width = 0.5,
      fill = query_color,
      alpha = 0.3,
      color = "grey30",
      outlier.size = 1
    ) +
    ggplot2::expand_limits(y = 0) +
    ggplot2::labs(x = "Neighbor (1 is the nearest)", y = "Distance") +
    plot_theme()
}

plot_theme <- function() {
  ggplot2::theme_minimal() +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      legend.position = "top"
    )
}

plot_points <- function(data, vars) {
  tibble::tibble(
    x = as.double(data[[vars[1]]]),
    y = as.double(data[[vars[2]]])
  )
}

check_plot_vars <- function(object, vars, call = rlang::caller_env()) {
  is_number <- vapply(
    object$data,
    function(x) is.numeric(x) || is.logical(x),
    logical(1)
  )
  if (is.null(vars)) {
    vars <- utils::head(intersect(object$cols, names(which(is_number))), 2)
    if (length(vars) < 2) {
      cli::cli_abort(
        c(
          "Two numeric columns are needed to plot the matches.",
          i = "Choose them with {.arg vars}, or use
               {.code type = \"distance\"}."
        ),
        call = call
      )
    }
    return(vars)
  }
  if (!is.character(vars) || length(vars) != 2 || anyNA(vars)) {
    cli::cli_abort("{.arg vars} must be two column names.", call = call)
  }
  check_columns(object$data, vars, "data", call = call)
  if (!all(is_number[vars])) {
    cli::cli_abort("{.arg vars} must be numeric columns.", call = call)
  }
  vars
}
