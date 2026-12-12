# Identify the resource archive with the package version being built.
resources_version <- read.dcf("DESCRIPTION", fields = "Version")[[1L]]
resources_archive <- paste0("form.tools-resources-", resources_version, ".zip")

# Locate the survey files supplied by form.model.
example_directory <- system.file("examples", "survey", package = "form.model")
example_files <- file.path(example_directory, c("form-model.yaml", "form.xlsx", "form-empty.xlsx"))
if (!nzchar(example_directory) || !all(file.exists(example_files)))
  stop("Install form.model with its survey example files.", call. = FALSE)

# Replace generated assets so removed files cannot remain in the site input.
website_assets <- "pkgdown/assets"
unlink(website_assets, recursive = TRUE)
dir.create(website_assets, recursive = TRUE, showWarnings = FALSE)
# Publish the SQL source model and queries with their original directory layout.
if (!file.copy("inst/examples", website_assets, recursive = TRUE, overwrite = TRUE))
  stop("Could not prepare package resource downloads.", call. = FALSE)
website_examples <- file.path(website_assets, "examples", "survey")

# Publish the schema used by the export specification.
if (!file.copy("inst/schema", website_assets, recursive = TRUE, overwrite = TRUE))
  stop("Could not prepare the export schema download.", call. = FALSE)

# Copy the example files without modifying the installed resources.
if (!all(file.copy(example_files, website_examples, overwrite = TRUE)))
  stop("Could not prepare example downloads.", call. = FALSE)

# Bundle both the packaged SQL example and the shared workbook resources.
zip::zipr(resources_archive, "examples", root = website_assets)

# Copy the licence used by the website footer and maintainer guide.
if (!file.copy("LICENSE", file.path(website_assets, "LICENSE"), overwrite = TRUE))
  stop("Could not prepare the website licence.", call. = FALSE)

site <- pkgdown::as_pkgdown()
local({
  # Let pkgdown render the shipped Markdown through its native home pages.
  pages <- list.files("inst/doc", pattern = "[.]md$", full.names = TRUE, recursive = TRUE)
  page_names <- basename(pages)
  indexes <- page_names == "index.md"
  page_names[indexes] <- paste0(basename(dirname(pages[indexes])), ".md")
  copies <- file.path(".github", page_names)
  if (anyDuplicated(copies) || any(file.exists(copies))) {
    stop("A Markdown page name is duplicated or already exists in .github.", call. = FALSE)
  }
  copied <- file.copy(pages, copies)
  on.exit(unlink(copies[copied]))
  if (!all(copied)) stop("Could not prepare the Markdown pages.", call. = FALSE)

  pkgdown::clean_site(site)
  pkgdown::build_site(site, new_process = FALSE, preview = FALSE,
    install = getOption("pkgdown.install", TRUE))

  # Point each source link at the installed document rather than its build copy.
  outputs <- file.path(site$dst_path, sub("[.]md$", ".html", page_names))
  for (i in seq_along(outputs)) {
    page <- readLines(outputs[[i]], warn = FALSE, encoding = "UTF-8")
    page <- gsub(copies[[i]], pages[[i]], page, fixed = TRUE)
    page <- gsub('href="\\.\\./(schema|examples)/', 'href="\\1/', page)
    writeLines(page, outputs[[i]], useBytes = TRUE)
  }
})
