#' @title nn2_tibble
#' @description This function performs nearest neighbor matching using the [RANN] package and returns a [tibble][tibble::tibble] of `control`s that most closely match the `case`s.
#' @param case A data frame containing the case data.
#' @param control A data frame containing the control data.
#' @param num_neighbors The number of nearest neighbors to find.
#' @param features A character vector of feature names to be used for matching.
#' @param ... Additional arguments to be passed to the [RANN::nn2()] function.
#' @return A `tibble` containing the matched `control`s.
#' @importFrom dplyr bind_rows select rename_with rename mutate left_join full_join row_number
#' @importFrom tidyr pivot_longer
#' @importFrom RANN nn2
#' @importFrom stringr str_replace str_remove
#' @importFrom tibble as_tibble
#' @importFrom stats model.matrix
#' @importFrom purrr map
#' @importFrom rlang .data
#'
#' @export nn2_tibble
#'
#' @examples
#' # Example usage
#'
#'   # load the required packages
#'   library(dplyr)
#'
#'     # Generate some example data
#'
#'     n_cases <- 5
#'     n_controls <- 1000000
#'
#'     case_data <- data.frame(
#'       id = 1:n_cases,
#'       feature1 = runif(n_cases),
#'       feature2 = runif(n_cases),
#'       feature3 = rnorm(n_cases),
#'       feature4 = rnorm(n_cases, mean = 2, sd = 0.5),
#'       feature5 = runif(n_cases),
#'       feature6 = rpois(n_cases, lambda=2)
#'       )
#'
#'     # Create a specific case out of an old one
#'
#'     the_one <- case_data %>%
#'       filter(id == 1) %>%
#'       mutate(feature1 = 0) %>%
#'       mutate(feature2 = 1) %>%
#'       mutate(feature3 = .5) %>%
#'       mutate(feature4 = 2*pi) %>%
#'       mutate(feature5 = .75) %>%
#'       mutate(feature6 = 42)
#'
#'     # Remove the old and put our specific case back in cases
#'     case_data <- case_data %>%
#'       filter(id != 1) %>%
#'       bind_rows(the_one) %>%
#'       arrange(id)
#'
#'     # Generate some example control data
#'
#'     control_data <- data.frame(
#'       id = 1:n_controls,
#'       feature1 = runif(n_controls),
#'       feature2 = runif(n_controls),
#'       feature3 = rnorm(n_controls),
#'       feature4 = rnorm(n_controls, mean = 2, sd = 0.5),
#'       feature5 = runif(n_controls),
#'       feature6 = rpois(n_controls, lambda=2)
#'       )
#'
#'     # Replace a control item with our specific case
#'
#'     control_data <- control_data %>%
#'       filter(id != 1) %>%
#'       bind_rows(the_one) %>%
#'       arrange(id)
#'
#'     # Perform nearest neighbor matching
#'     matched_controls <- nn2_tibble(
#'       case_data, control_data,
#'       num_neighbors = 3,
#'       features = c("feature1", "feature2", "feature3", "feature4", "feature5", "feature6"),
#'       )
#'
#'     # our specific case is in both decks because we placed him there
#'
#'     matched_controls %>%
#'       filter(.case_id == 1 | .control_id == 1) %>%
#'       filter(id == 1) %>%
#'       filter(.distance == 0) %>%
#'       glimpse()
#'
#'
#'     # some other matches to our specific case
#'
#'     matched_controls  %>%
#'       filter(.case_id == 1) %>%
#'       filter(.control_id != 1)  %>%
#'       glimpse()
#'

nn2_tibble <- function(case, control, num_neighbors, features, ..., .debug = FALSE) {

  if(.debug == TRUE){
    browser()
  }

  n_cases <- nrow(case)
  n_controls <- nrow(control)

  all_data <- bind_rows(case, control)

  all_data.features <- all_data %>%
    select(all_of(features))

  all_data.M <- model.matrix(~., data = all_data.features)[,-1]

  case_data.M <- all_data.M[1:n_cases, ]
  control_data.M <- all_data.M[(n_cases + 1):(n_cases + n_controls), ]

  rr_nn2 <- RANN::nn2(
    data = control_data.M,
    query = case_data.M,
    k = num_neighbors,
    ...
  )

  nn.idx <- rr_nn2$nn.idx

  nn_idx_tibble <- as_tibble(nn.idx,
                             .name_repair = 'universal',
                             rownames = '.case_id') %>%
    rename_with(
      ~ stringr::str_replace(.x,"...", "nn_"),
    ) %>%
    rename(.case_id = nn_se_id) %>%
    tidyr::pivot_longer(
      cols = -.case_id,
      names_to = ".nn",
      values_to = ".control_id"
    )

  nn.dists <- rr_nn2$nn.dists

  nn_dists_tibble <- as_tibble(nn.dists,
                               .name_repair = 'universal',
                               rownames = '.case_id') %>%
    rename_with(
      ~ stringr::str_replace(.x,"...", "nn_"),
    ) %>%
    rename(.case_id = nn_se_id) %>%
    tidyr::pivot_longer(
      cols = -.case_id,
      names_to = ".nn",
      values_to = ".distance"
    )

  RANN_results <- nn_idx_tibble %>%
    full_join(nn_dists_tibble, by = c(".case_id", ".nn")) %>%
    mutate(.case_id = as.integer(.case_id)) %>%
    rename(
      .match_number = .nn
    ) %>%
    mutate(
      .match_number = as.integer(stringr::str_remove(.match_number, "nn_")),
    )

  matched_controls <- RANN_results %>%
    left_join(control %>%
              mutate(.control_id = row_number()),
              by = c(".control_id" = ".control_id"))

  # results <- list(
  #   RANN_results = RANN_results,
  #   matched_controls = matched_controls
  # )
  #
  # class(results) <- c("RANN_results", class(results))

  return(matched_controls)
}










