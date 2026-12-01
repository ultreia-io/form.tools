## Check results

The local `R CMD check --as-cran` on Linux with R 4.6.2 reported 0 errors,
1 warning and 0 notes. The incoming check reported that db.tools was
unavailable from CRAN or Bioconductor and that two website links returned
404. The package tests passed with the published form.model 0.8.0 archive.

## Release summary

This version loads model tables from CSV and SQL and runs model-driven
exports. It uses db.tools for database access and form.model for form
definitions and workbook layouts.
