# form.tools 0.7.0

* [dependencies] Require form.model 0.13.0 and db.tools 0.2.0.
* [docs] Group the terminology, export specification and example downloads under Docs. The survey ZIP now includes both YAML schemas.
* [build] Reuse the package checked on Linux across platform checks, site deployment and releases.

# form.tools 0.6.0

* [dependencies] Install form.model from its latest GitHub release.
* [dependencies] Install db.tools from its latest GitHub release.

# form.tools 0.5.1

* [dependencies] Install form.model from its 0.11.0 GitHub release.

# form.tools 0.5.0

* [dependencies] Require form.model 0.10.0.
* [feature] Leave missing export values blank and report conversion failures.
* [feature] Require an explicit output directory when splitting a workbook.
* [docs] Publish the export specification and its schema.

# form.tools 0.4.0

* [feature] Split workbooks by copying declared fixed-cell fields by address. Missing source cells are treated as empty, and extra cells do not block splitting.
* [dependencies] Require form.model 0.9.0 from its GitHub tag.

# form.tools 0.3.0

* [feature] Load model tables from CSV files or SQL queries, with a db.tools backend for database connections.
* [feature] Read versioned export plans, run row and field rules, and write the resulting workbook while preserving selected template cells.
* [docs] Add runnable survey examples and publish the example resources in a versioned ZIP archive.
* [dependencies] Require form.model 0.8.0 from its GitHub release.
* [build] Show archive creation and R CMD check separately in CI. Check all four environments before release and make CRAN submission opt-in.

# form.tools 0.2.0

* [feature] Write typed data into empty forms using model-defined field names while preserving template formatting.
* [docs] Document writing and splitting with runnable survey examples.
* [dependencies] Require form.model >= 0.6.2 from CRAN.
* [build] Add full CRAN checks, shared caches and Codecov coverage.
* [build] Submit GitHub release archives to CRAN with duplicate protection.
* [build] Use standard pkgdown builds with prepared download assets.

# form.tools 0.1.1

* Preserve source date and datetime formats when splitting workbooks.

# form.tools 0.1.0

* Split workbooks by model keys, preserving templates and shared data.
* Name outputs using the source filename and root key; never overwrite existing files.
