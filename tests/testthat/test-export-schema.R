test_that("export YAML selects a supported version and reports schema error locations", {
  path <- withr::local_tempfile(fileext = ".yaml")
  sheet <- c("source: {root: surveys}", "sheets: {META: {fields_from: meta}}")
  configurations <- list(
    list("schema_version: 1", sheet, "$.schema_version", "version string"),
    list('schema_version: "2.0.0"', sheet, "$.schema_version", "unsupported schema version"),
    list('schema_version: "1.0.0"', c("source: {}", sheet[2L]), "$.source.root", "missing required property"),
    list('schema_version: "1.0.0"', c(sheet, "extra: true"), "$.extra", "unsupported property"),
    list('schema_version: "1.0.0"', c(sheet[1L], "sheets: {bad key: {fields_from: meta}}"),
      "$.sheets.bad key", "required pattern")
  )

  for (configuration in configurations) {
    writeLines(c(configuration[[1L]], configuration[[2L]]), path)
    error <- expect_error(read_form_export(path), class = "form_export_error")
    expect_identical(error$path, configuration[[3L]])
    expect_match(conditionMessage(error), configuration[[4L]], fixed = TRUE)
  }
})

test_that("export YAML rejects ambiguous blocks and incompatible input bindings", {
  path <- withr::local_tempfile(fileext = ".yaml")
  header <- c('schema_version: "1.0.0"', "source: {root: surveys}", "sheets:")
  row_rule <- "    rows: {rule: each, inputs: {records: {sheet: surveys}}}"
  failures <- list(
    list("  META: {fields_from: meta, rows: {rule: each}}", "$.sheets.META",
      "fields_from cannot be combined"),
    list("  META: {fields_from: meta, preserve_fields: []}", "$.sheets.META.preserve_fields",
      "requires at least 1 items"),
    list(c("  Data:", "    rows: {rule: each, inputs: {records: {sheet: surveys, field: id}}}",
      "    fields: {id: {}}"), "$.sheets.Data.rows.inputs.records", "source data frame binding"),
    list(c("  Data:", row_rule, "    fields: {id: {inputs: {value: {input: meta, field: id}}}}"),
      "$.sheets.Data.fields.id.inputs.value", "caller input cannot include"),
    list(c("  Data:", row_rule, "    fields: {id: {inputs: {value: {model: target, field: id}}}}"),
      "$.sheets.Data.fields.id.inputs.value", "target field binding requires"),
    list(c("  Data:", row_rule, "    fields: {id: {inputs: {value: {fields: [id, id]}}}}"),
      "$.sheets.Data.fields.id.inputs.value", "list of distinct fields")
  )

  for (failure in failures) {
    writeLines(c(header, failure[[1L]]), path)
    error <- expect_error(read_form_export(path), class = "form_export_error")
    expect_identical(error$path, failure[[2L]])
    expect_match(conditionMessage(error), failure[[3L]], fixed = TRUE)
  }
})

test_that("export YAML rejects special syntax while allowing it inside text", {
  path <- withr::local_tempfile(fileext = ".yaml")
  header <- c('schema_version: "1.0.0"', "source: {root: surveys}", "sheets:")
  for (line in c("  META: &meta {fields_from: meta}", "  META: *meta",
      "  META: !example meta", "  META: {<<: {fields_from: meta}}")) {
    writeLines(c(header, line), path)
    error <- expect_error(read_form_export(path), class = "form_export_error")
    expect_identical(error$path, "$ (line 4)")
    expect_match(conditionMessage(error), "anchors, aliases, merges", fixed = TRUE)
  }

  writeLines(c(header, "  123: {fields_from: meta}"), path)
  capture.output(error <- expect_error(read_form_export(path), class = "form_export_error"),
    type = "message")
  expect_identical(error$path, "$")

  writeLines(c(header, "  Data:",
    "    rows: {rule: each, inputs: {records: {sheet: surveys}}}",
    "    fields:",
    "      id:",
    "        note: |",
    "          --- &anchor *alias # literal",
    "      optional: {status: omitted, note: 'It''s a literal: !tag'}"), path)
  export <- read_form_export(path)
  expect_identical(export$sheets$Data$rows$status, EXPORT_DECLARATION_STATUS_SPECIFIED)
  expect_identical(export$sheets$Data$fields$id$rule, "id")
  expect_identical(export$sheets$Data$fields$id$note, "--- &anchor *alias # literal\n")
  expect_identical(export$sheets$Data$fields$optional$note, "It's a literal: !tag")
})

test_that("export YAML locates invalid statuses and incomplete sheet declarations", {
  path <- withr::local_tempfile(fileext = ".yaml")
  header <- c('schema_version: "1.0.0"', "source: {root: surveys}", "sheets:", "  Data:")
  cases <- list(
    list("    rows: {status: ignored}", "    fields: {id: {}}", ".rows.status", "unsupported value"),
    list("    rows: {status: omitted}", NULL, ".fields", "missing required property"),
    list("    rows: {}", "    fields: {id: {}}", ".rows.status", "required when no rule is named"),
    list("    rows: {status: specified}", "    fields: {id: {}}", ".rows.rule",
      "specified declarations require a rule")
  )
  for (case in cases) {
    writeLines(c(header, case[[1L]], case[[2L]]), path)
    error <- expect_error(read_form_export(path), class = "form_export_error")
    expect_identical(error$path, paste0("$.sheets.Data", case[[3L]]))
    expect_match(conditionMessage(error), case[[4L]], fixed = TRUE)
  }
})
