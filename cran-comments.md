## Check results

`R CMD check --as-cran` results across the tested environments: 0 errors, 1 warning and 1 note.

* Local computer — Linux Mint 22.3, R 4.6.2.
* GitHub Actions — Ubuntu, R 4.6.2.
* GitHub Actions — Ubuntu, R-devel (2026-12-05, r91033).
* GitHub Actions — macOS, R 4.6.2.
* GitHub Actions — Windows, R 4.6.2 (UCRT).

The warning reports that the required dependency `db.tools` is unavailable from CRAN or Bioconductor.

The note flags `Remotes` as an unrecognized field in `DESCRIPTION`. It specifies the GitHub versions of `db.tools` and `form.model` to install.

## Response to CRAN review

* Reworded the DESCRIPTION opening. The workbook operations follow the form
  model's declared keys and layouts. We are unaware of published references
  describing the methods implemented here.
* Rebuilt the Getting started vignette with executable examples using the
  bundled survey model. Moved the Terminology glossary to a static Markdown
  document shipped with the package and published on its website.
* `split_form_workbook()` requires an explicit output directory. Workbook
  extraction uses the R session's temporary directory. Examples use paths
  under `tempdir()` and remove their output.

## Release summary

* Leave missing export values blank and report conversion failures.
* Require an explicit output directory when splitting a workbook.
* Require form.model 0.10.0.
