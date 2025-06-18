test_that("nn2_tibble works", {


  library('dplyr')
  library('tidyRANN')

  n_cases <- sample(3:7,  size = 1, replace = FALSE)
  n_controls <- 10^(sample(5:7,  size = 1, replace = FALSE))
  num_neighbors = sample(3:5,  size = 1, replace = FALSE)

  case_data <- data.frame(
    id = 1:n_cases,
    feature1 = runif(n_cases),
    feature2 = runif(n_cases),
    feature3 = rnorm(n_cases),
    feature4 = rnorm(n_cases, mean = 2, sd = 0.5),
    feature5 = runif(n_cases),
    feature6 = rpois(n_cases, lambda=2)
  )

  # Create a specific case out of an old one
  the_one <- case_data %>%
    filter(id == 1) %>%
    mutate(feature1 = 0) %>%
    mutate(feature2 = 1) %>%
    mutate(feature3 = .5) %>%
    mutate(feature4 = 2*pi) %>%
    mutate(feature5 = .75) %>%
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
    feature6 = rpois(n_controls, lambda=2)
  )

  # Replace a control item with our specific case
  control_data <- control_data %>%
    filter(id != 1) %>%
    bind_rows(the_one) %>%
    arrange(id)

  # Find the nearest neighbors

  matched_controls <- nn2_tibble(
    case_data, control_data,
    num_neighbors = num_neighbors,
    features = c("feature1", "feature2", "feature3", "feature4", "feature5", "feature6"),
  )



  expect_equal(nrow(matched_controls), num_neighbors*n_cases)
  expect_equal(
    tibble::as_tibble(the_one),
    matched_controls %>%
      filter(.case_id == 1 | .control_id == 1) %>%
      filter(.distance == 0) %>%
      select(all_of(colnames(the_one)))
  )

})
