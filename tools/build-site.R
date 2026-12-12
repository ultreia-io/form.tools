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

# Publish both schemas used by the survey example.
model_schema <- system.file("schema", "form-model-1.0.0.yaml", package = "form.model", mustWork = TRUE)
if (!file.copy("inst/schema", website_assets, recursive = TRUE) ||
    !file.copy(model_schema, file.path(website_assets, "schema")))
  stop("Could not prepare the schema downloads.", call. = FALSE)

# Copy the example files without modifying the installed resources.
if (!all(file.copy(example_files, website_examples, overwrite = TRUE)))
  stop("Could not prepare example downloads.", call. = FALSE)

# Publish a stable link and a versioned copy of the same download.
zip::zipr(resources_archive, c("schema", "examples"), root = website_assets)
if (!file.copy(file.path(website_assets, resources_archive),
    file.path(website_assets, "form.tools-resources.zip")))
  stop("Could not prepare the stable resource download.", call. = FALSE)

# Copy the licence used by the website footer and maintainer guide.
if (!file.copy("LICENSE", file.path(website_assets, "LICENSE"), overwrite = TRUE))
  stop("Could not prepare the website licence.", call. = FALSE)

site <- pkgdown::as_pkgdown()
local({
  # Let pkgdown render the shipped Markdown through its native home pages.
  pages <- list.files("inst/doc", pattern = "[.]md$", full.names = TRUE)
  page_names <- basename(pages)
  copies <- file.path(".github", page_names)
  if (any(file.exists(copies))) stop("Markdown pages already exist in .github.", call. = FALSE)
  copied <- file.copy(pages, copies)
  on.exit(unlink(copies[copied]))
  if (!all(copied)) stop("Could not prepare the Markdown pages.", call. = FALSE)

  pkgdown::clean_site(site, force = TRUE)
  pkgdown::build_site(site, new_process = FALSE, preview = FALSE,
    install = getOption("pkgdown.install", TRUE))
})

static_pages <- sub("[.]md$", ".html", list.files("inst/doc", pattern = "[.]md$"))
# Make generated links to this site independent of its deployment address.
site_url <- yaml::read_yaml("_pkgdown.yml")$url
for (page_path in list.files("docs", pattern = "[.]html$", recursive = TRUE)) {
  page_directory <- dirname(page_path)
  page_depth <- if (page_directory == ".") 0L else length(strsplit(page_directory, "/", fixed = TRUE)[[1L]])
  page_prefix <- paste(rep("../", page_depth), collapse = "")
  page_file <- file.path("docs", page_path)
  page_html <- readLines(page_file, warn = FALSE)
  for (attribute in c('href="', 'src="')) {
    page_html <- gsub(paste0(attribute, site_url, '"'),
      paste0(attribute, page_prefix, 'index.html"'), page_html, fixed = TRUE)
    page_html <- gsub(paste0(attribute, site_url), paste0(attribute, page_prefix), page_html, fixed = TRUE)
  }
  if (page_path %in% static_pages) {
    # Installed Markdown links reach sibling package directories from doc/.
    page_html <- gsub('href="\\.\\./(schema|examples)/', 'href="\\1/', page_html)
    source_name <- sub("[.]html$", ".md", page_path)
    page_html <- gsub(paste0(".github/", source_name), paste0("inst/doc/", source_name),
      page_html, fixed = TRUE)
  }
  writeLines(page_html, page_file)
}
