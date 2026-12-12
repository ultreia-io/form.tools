# Maintainer guide

`develop` is the integration branch. `main` contains releases. Implementation branches use `feature/`.

## Code organization

The files organize functions in one package namespace. You do not source each file separately.

| File                   | Responsibility                                                          |
| ---------------------- | ----------------------------------------------------------------------- |
| `split.R`              | Select related records and publish split workbooks.                     |
| `read.R`               | Load model tables from CSV files or through a SQL backend.              |
| `export.R`             | Prepare and run export rules across source and target form models.      |
| `export-cache.R`       | Store and retrieve identifiers within one export run.                   |
| `export-constants.R`   | Define statuses for export declarations, results and diagnostics.       |
| `export-schema.R`      | Read and check YAML export configurations against the versioned schema. |
| `write.R`              | Encode typed data and write forms using model-defined field names.      |
| `workbook.R`           | Read XLSX parts and populate templates while preserving workbook parts. |
| `form.tools-package.R` | Provide package-level documentation.                                    |

Workbook operations consume `form.model` through its public API.
`xml2` reads and writes worksheet XML; `zip` assembles output XLSX archives.

`read_form_tables()` selects SQL files using the form model and checks the returned columns.

`sql_table_loader()` delegates query execution and parameter binding to `db.tools`.

`read_form_csv_tables()` reads CSV fields as text and converts columns using the form model.

The SQL example and integration tests use in-memory SQLite databases through `RSQLite`.

## Local verification

Run from the package root with development dependencies and LaTeX installed:

```sh
# Generate documentation, run all checks and build the website.
Rscript tools/check.R
```

This generates documentation, runs tests, builds and checks the archive with `--as-cran`, then builds the website.

Local and CI checks share the CRAN mirror settings in `tools/check.Renviron`. CI fails on errors, warnings, or an incomplete check.

See [CI workflows](https://github.com/ultreia-io/form.tools/blob/develop/.github/CI.md) for the triggers, artifacts and diagram of each of the eight workflows.
The README links to the coverage reports for `develop` and `main`.

Archives and check output stay in `build/`.

`roxygen2`, `rcmdcheck`, and `pkgload` are development tools, not runtime dependencies.

Review coverage gaps for missing behaviour. Check installed resources, runnable examples, and website navigation.

## Website

Website builds use `pkgdown`, `RSQLite` and `zip`, declared in `Config/Needs/website`.

Run from the package root with website dependencies installed:

``` r
# Build the website with pkgdown.
source("tools/build-site.R")
```

The site build publishes the files listed in [Example files and schemas](https://ultreia-io.github.io/form.tools/03-example-files-and-schemas.html).
It combines the SQL and export examples from `inst/examples/survey/` with the workbook model and templates installed by `form.model`.

The stable download `form.tools-resources.zip` and its versioned copy `form.tools-resources-<version>.zip` contain the same `examples/survey/` and `schema/` directories.

## GitHub Release

1. **Prepare the release on `develop`:**

   1. **Prepare the release files:** update the version in `DESCRIPTION`, finalize `NEWS.md`, `cran-comments.md` and documentation.
   2. **Perform the [local checks](#local-verification).**
   3. **Commit the changes:** use `[form.tools] Release <version>`.
   4. **Push the release commit.**

2. **Start the release on GitHub:**

   1. Open **Actions → Release - Start**.
   2. Click **Run workflow**, select `develop`, then click **Run workflow** to confirm.
   3. Wait for Release - Start to confirm the checks, record the `checked-package` artifact ID and open the release PR.

3. **Merge the release PR:**

   1. Review the release PR and click **Merge pull request**, then **Confirm merge**.
   2. Merging automatically starts the **Release - Finish** workflow.

**Release - Finish** verifies that the merged files match the checked commit. It publishes the checked
R package (`.tar.gz`) and its checksum file (`.tar.gz.sha256`) on GitHub and deploys the documentation.
Set the repository Actions variable `SUBMIT_TO_CRAN` to `true` to submit the same package to CRAN.

### Enable CRAN submission

The **Submit to CRAN** job is skipped by default. Enable it when the package's required dependencies are on CRAN.

1. Open the repository's **Settings → Secrets and variables → Actions → Variables**.
2. Click **New repository variable** and set `SUBMIT_TO_CRAN` to `true`.

To disable submission, remove the variable or set it to `false`.

## Manual CRAN submission

Use this fallback only if the release has not already been submitted by CI.

Start from a clean working tree. Replace `version` with the release version to submit.

```sh
# Fetch the published release tags.
git fetch origin --tags
# Check out the release tag.
git switch --detach version
```

Run these commands in R from the package root, with `devtools` installed.

```r
# Build and run R CMD check --as-cran, including the PDF manual and incoming checks.
devtools::check(args = "--as-cran", manual = TRUE, remote = TRUE, error_on = "warning")

# After resolving errors and warnings and reviewing NOTES, submit the release to CRAN.
devtools::submit_cran()
```

This manual route rebuilds from the release tag. CI submits the package published on GitHub.

Confirm CRAN's email, then wait for its checks and response.

## License

LGPL-2.1. See [LICENSE](LICENSE).
