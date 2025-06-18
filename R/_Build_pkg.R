usethis::use_tidy_description()


detach('tidyRANN')

#"major", "minor", "patch", "dev"

#usethis::use_release_issue(version = which_version)

# usethis::use_package('R', type = "Depends", min_version = TRUE)
# usethis::use_package('RANN', type = "Imports", min_version = TRUE)
# usethis::use_package('dplyr', type = "Imports", min_version = TRUE)
# usethis::use_package('magrittr', type = "Imports", min_version = TRUE)
# usethis::use_package('purrr', type = "Imports", min_version = TRUE)
# usethis::use_package('rlang', type = "Imports", min_version = TRUE)
# usethis::use_package('stringr', type = "Imports", min_version = TRUE)
# usethis::use_package('tibble', type = "Imports", min_version = TRUE)
# usethis::use_package('tidyr', type = "Imports", min_version = TRUE)
# usethis::use_package('tidyverse', type = "Suggests", min_version = TRUE)
# usethis::use_package('tidymodels', type = "Suggests", min_version = TRUE)


{
  rm(list = ls())
  rstudioapi::restartSession()
}

devtools::load_all()
devtools::document()
# covr::package_coverage() # covr::zero_coverage(covr::package_coverage())
devtools::test()
devtools::check(cran = FALSE, args = c("--no-tests"))
#devtools::check(cran = FALSE)
which_version <- "patch" #"major", "minor", "patch", "dev"
usethis::use_version(which = which_version, push = FALSE)

{
  rm(list = ls())
  rstudioapi::restartSession()
}

devtools::install()

library('tidyRANN')

{
  rm(list = ls())
  rstudioapi::restartSession()
}

knitr::knit(here::here('README.Rmd'))#, output_format = "github_document")

list.files(here::here('docs'), pattern = "tidyRANN.*\\.pdf$", full.names = TRUE) |>
  unlink()

{
  build_manual_linked <- function (pkg = ".", path = NULL) {
    pkg <- devtools::as.package(pkg)
    path <- path %||% fs::path_dir(pkg$path)
    name <- paste0(pkg$package, "_", pkg$version, ".pdf", collapse = " ")
    tryCatch(msg <- callr::rcmd("Rd2pdf", cmdargs = c("--force --hyperlinks",
                                                      paste0("--output=", path, "/", name), pkg$path), fail_on_status = TRUE,
                                stderr = "2>&1", spinner = FALSE), error = function(e) {
                                  cat(e$stdout)
                                  cli::cli_abort("Failed to build manual")
                                })
    cat(msg$stdout)
    invisible(msg)
  }

  build_manual_linked(pkg = ".", path = here::here("docs")) #devtools::build_manual(pkg = ".", path = here::here("docs"))
  }

{
  rm(list = ls())
  rstudioapi::restartSession()
}

pkgdown::build_site()

system("git add *")

commit_message <- function(message){
  m <- paste0('git commit -m "',message,'"')
  system(m)
}

#system('git commit --no-verify')

commit_message(
  "
make page
  ")

# add tag

tag_message <- paste0(
  paste0("git tag -a "),
  paste0("v.",packageVersion("tidyRANN")),
  paste0(" -m "),
  paste0('"tidyRANN version ', packageVersion("tidyRANN"),'"')
)

# tag_message

system(tag_message)

# Push the tag to your remote repository
tag_commit <- paste0("git push origin ",paste0("v.",packageVersion("tidyRANN")))

#tag_commit

system(tag_commit)

system('git push')
