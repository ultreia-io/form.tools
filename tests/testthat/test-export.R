test_that("export plans resolve row and field callbacks separately", {
  survey_model <- form.model::read_form_model(
    system.file("examples", "survey", "form-source.yaml", package = "form.tools"))
  survey_export <- read_form_export("examples/survey/export.yaml", "form.tools")
  row_rules <- list(each = function(inputs, context, parameters) {
    as.list(seq_len(nrow(inputs$records)))
  })
  field_rules <- list(copy = function(inputs, context, parameters) inputs$value)

  plan <- prepare_form_export(survey_model, survey_model, survey_export$source$root,
    survey_export$sheets, row_rules = row_rules, field_rules = field_rules)
  observations <- data.frame(survey = "S01", count = 3L)
  result <- run_form_export(plan, list(surveys = data.frame(id = "S01"), observations = observations))
  expect_identical(result$tables$observations, observations)
  expect_equal(nrow(result$diagnostics), 0L)

  expect_error(
    prepare_form_export(survey_model, survey_model, survey_export$source$root,
      survey_export$sheets, row_rules = list(), field_rules = c(row_rules, field_rules)),
    "observations rows: no registered row rule each", fixed = TRUE
  )
  expect_error(
    prepare_form_export(survey_model, survey_model, survey_export$source$root,
      survey_export$sheets, row_rules = c(row_rules, field_rules), field_rules = list()),
    "observations.survey: no registered field rule copy", fixed = TRUE
  )
})

test_that("missing field results follow requiredness in the target model", {
  source_model <- form.model::read_form_model(
    system.file("examples", "survey", "form-source.yaml", package = "form.tools"))
  required_definition <- form.model::form_definition(source_model)
  required_definition$sheets$observations$fields$count$mandatory <- TRUE
  required_model <- form.model::as_form_model(required_definition)
  survey_export <- read_form_export("examples/survey/export.yaml", "form.tools")
  survey_export$sheets$observations$fields$count$rule <- "read_count"
  row_rules <- list(each = function(inputs, context, parameters) {
    as.list(seq_len(nrow(inputs$records)))
  })
  source_tables <- list(
    surveys = data.frame(id = "S01"),
    observations = data.frame(survey = "S01", count = NA_integer_)
  )
  export_count <- function(target_model, callback) {
    field_rules <- list(copy = function(inputs, context, parameters) inputs$value, read_count = callback)
    plan <- prepare_form_export(source_model, target_model, survey_export$source$root,
      survey_export$sheets, row_rules = row_rules, field_rules = field_rules)
    run_form_export(plan, source_tables)
  }

  for (callback in list(function(inputs, context, parameters) inputs$value,
                        function(inputs, context, parameters) NULL)) {
    optional <- export_count(source_model, callback)
    expect_identical(optional$tables$observations$count, NA_integer_)
    expect_equal(nrow(optional$diagnostics), 0L)

    required <- export_count(required_model, callback)
    expect_identical(required$tables$observations$count, NA_integer_)
    expect_identical(required$diagnostics$field, "count")
    expect_identical(required$diagnostics$status, "missing_value")
  }

  unresolved <- export_count(source_model, function(inputs, context, parameters) {
    list(status = "unresolved", message = "Review the source value.")
  })
  expect_identical(unresolved$tables$observations$count, NA_integer_)
  expect_identical(unresolved$diagnostics$status, "unresolved")
})

test_that("field warnings keep the value and allow a complete export to be written", {
  survey_model <- form.model::read_form_model(
    system.file("examples", "survey", "form-source.yaml", package = "form.tools"))
  survey_export <- read_form_export("examples/survey/export.yaml", "form.tools")
  survey_export$sheets$surveys <- list(
    rows = list(rule = "each", inputs = list(records = list(sheet = "surveys"))),
    fields = list(id = list(rule = "copy", inputs = list(value = list(field = "id"))))
  )
  survey_export$sheets$observations$fields$count$rule <- "read_count"
  plan <- prepare_form_export(survey_model, survey_model, survey_export$source$root,
    survey_export$sheets,
    row_rules = list(each = function(inputs, context, parameters) as.list(seq_len(nrow(inputs$records)))),
    field_rules = list(
      copy = function(inputs, context, parameters) inputs$value,
      read_count = function(inputs, context, parameters) {
        list(status = "warning", value = inputs$value, message = "Review the count.",
          details = list(omitted = 1L))
      }
    )
  )
  source_tables <- list(surveys = data.frame(id = "S01"),
    observations = data.frame(survey = "S01", count = 3L))
  result <- run_form_export(plan, source_tables)
  expect_identical(result$tables$observations$count, 3L)
  expect_identical(result$diagnostics$status, "warning")
  expect_identical(result$diagnostics$details[[1L]], list(omitted = 1L))
  expect_true(result$ready_to_write)

  source_tables$observations$count <- NA_integer_
  invalid <- run_form_export(plan, source_tables)
  expect_identical(invalid$diagnostics$status, "rule_error")
  expect_false(invalid$ready_to_write)
})

test_that("row warnings keep the selection and can report an empty selection", {
  survey_model <- form.model::read_form_model(
    system.file("examples", "survey", "form-source.yaml", package = "form.tools"))
  survey_export <- read_form_export("examples/survey/export.yaml", "form.tools")
  row_rules <- list(each = function(inputs, context, parameters) {
    groups <- as.list(which(inputs$records$count > 0L))
    list(status = EXPORT_RESULT_STATUS_WARNING, groups = groups,
      message = "Some observations were skipped.", details = list(selected = length(groups)))
  })
  plan <- prepare_form_export(survey_model, survey_model, survey_export$source$root,
    survey_export$sheets, row_rules, list(copy = function(inputs, context, parameters) inputs$value))
  data <- list(surveys = data.frame(id = "S01"),
    observations = data.frame(survey = c("S01", "S01"), count = c(0L, 3L)))

  result <- run_form_export(plan, data)
  expect_identical(result$tables$observations$count, 3L)
  expect_identical(result$diagnostics$status, "warning")
  expect_identical(result$diagnostics$details[[1L]], list(selected = 1L))

  data$observations$count <- c(0L, 0L)
  result <- run_form_export(plan, data)
  expect_equal(nrow(result$tables$observations), 0L)
  expect_identical(result$diagnostics$status, "warning")
  expect_identical(result$diagnostics$details[[1L]], list(selected = 0L))
})

metadata_export_fixture <- function() {
  example <- survey_example()
  target <- form.model::form_definition(example$model)
  target$sheets <- target$sheets["Metadata"]
  target_model <- form.model::as_form_model(target)
  source_model <- form.model::read_form_model(
    system.file("examples", "survey", "form-source.yaml", package = "form.tools"))
  path <- withr::local_tempfile(fileext = ".yaml")
  writeLines(c('schema_version: "1.0.0"', "source: {root: surveys}", "sheets:",
    "  Metadata: {fields_from: meta, preserve_fields: [submission]}"), path)
  configuration <- read_form_export(path)
  plan <- prepare_form_export(source_model, target_model, configuration$source$root,
    configuration$sheets, row_rules = list(), field_rules = list())
  data <- list(surveys = data.frame(id = "S01"),
    observations = data.frame(survey = character(), count = integer()))
  list(plan = plan, data = data, target = target_model, template = example$source)
}

test_that("a META block writes caller values and preserves template fields", {
  fixture <- metadata_export_fixture()
  date <- as.Date("2026-11-25")
  result <- run_form_export(fixture$plan, fixture$data,
    inputs = list(meta = list(date = date, comment = "Reviewed", submission = "999")))

  expect_identical(result$tables$Metadata,
    data.frame(date = date, contact_email = NA_character_, comment = "Reviewed"))
  expect_identical(result$preserve_fields, list(Metadata = "submission"))
  expect_identical(result$source_rows$Metadata, list(NULL))
  expect_equal(nrow(result$diagnostics), 0L)
  expect_true(result$ready_to_write)

  output <- withr::local_tempfile(fileext = ".xlsx")
  write_form_workbook(result$tables, fixture$target, fixture$template, output,
    preserve_fields = result$preserve_fields)
  metadata <- readxl::read_excel(output, sheet = "Metadata", range = "C2:C5",
    col_names = FALSE, col_types = "text", .name_repair = "minimal")
  template_submission <- readxl::read_excel(fixture$template, sheet = "Metadata",
    range = "C2", col_names = FALSE, col_types = "text", .name_repair = "minimal")[[1L]]
  expect_false(is.na(template_submission))
  expect_false(identical(template_submission, "999"))
  expect_identical(metadata[[1L]][c(1L, 3L, 4L)], c(template_submission, NA_character_, "Reviewed"))
  written_date <- readxl::read_excel(output, sheet = "Metadata", range = "C3",
    col_names = FALSE, col_types = "date", .name_repair = "minimal")[[1L]]
  expect_identical(as.Date(written_date, tz = "UTC"), date)
})

test_that("a META block distinguishes missing required fields from invalid values", {
  fixture <- metadata_export_fixture()
  missing <- run_form_export(fixture$plan, fixture$data,
    inputs = list(meta = list(comment = "   ", contact_email = NA_character_)))

  expect_identical(missing$tables$Metadata,
    data.frame(date = as.Date(NA_character_), contact_email = NA_character_, comment = NA_character_))
  expect_identical(missing$diagnostics$field, "date")
  expect_identical(missing$diagnostics$status, EXPORT_RESULT_STATUS_MISSING_VALUE)
  expect_match(missing$diagnostics$message, "inputs.meta.date", fixed = TRUE)
  expect_false(missing$ready_to_write)

  invalid <- run_form_export(fixture$plan, fixture$data,
    inputs = list(meta = list(date = "2026-11-25", comment = c("One", "Two"))))
  expect_identical(invalid$diagnostics$field, c("date", "comment"))
  expect_identical(invalid$diagnostics$sheet, rep("Metadata", 2L))
  expect_identical(invalid$diagnostics$row, rep(1L, 2L))
  expect_identical(invalid$diagnostics$status, rep(EXPORT_RESULT_STATUS_INVALID_VALUE, 2L))
  expect_identical(invalid$tables$Metadata, missing$tables$Metadata)
  expect_false(invalid$ready_to_write)

  expect_error(run_form_export(fixture$plan, fixture$data, inputs = list(meta = "wrong")),
    "inputs.meta must be a named list", fixed = TRUE)
})

survey_export_fixture <- function() {
  model <- form.model::read_form_model(
    system.file("examples", "survey", "form-source.yaml", package = "form.tools"))
  export <- read_form_export("examples/survey/export.yaml", "form.tools")
  export$sheets$surveys <- list(
    rows = list(rule = "each", inputs = list(records = list(sheet = "surveys"))),
    fields = list(id = list(rule = "copy", inputs = list(value = list(field = "id"))))
  )
  list(
    model = model,
    sheets = export$sheets,
    data = list(surveys = data.frame(id = "S01"),
      observations = data.frame(survey = "S01", count = 3L)),
    row_rules = list(each = function(inputs, context, parameters) {
      as.list(seq_len(nrow(inputs$records)))
    }),
    field_rules = list(copy = function(inputs, context, parameters) inputs$value)
  )
}

test_that("field rules receive caller inputs and target field definitions", {
  fixture <- survey_export_fixture()
  fixture$sheets$observations$fields$count <- list(rule = "calculate", inputs = list(
    increment = list(input = "increment"),
    definition = list(model = "target", sheet = "observations", field = "count"),
    count = list(field = "count")
  ))
  fixture$field_rules$calculate <- function(inputs, context, parameters) {
    expect_identical(inputs$definition$type, "integer")
    expect_identical(inputs$increment, 2L)
    inputs$count + inputs$increment
  }

  plan <- prepare_form_export(fixture$model, fixture$model, "surveys", fixture$sheets,
    fixture$row_rules, fixture$field_rules)
  result <- run_form_export(plan, fixture$data, inputs = list(increment = 2L))
  expect_identical(result$tables$observations$count, 5L)
  expect_identical(result$ready_to_write, TRUE)

  fixture$sheets$observations$fields$count$inputs$definition$field <- "unknown"
  expect_error(prepare_form_export(fixture$model, fixture$model, "surveys", fixture$sheets,
    fixture$row_rules, fixture$field_rules), "observations.count definition: unknown target field")
})

test_that("export follows numeric parent keys and rejects inconsistent source rows", {
  fixture <- survey_export_fixture()
  definition <- form.model::form_definition(fixture$model)
  definition$sheets$surveys$fields$id$type <- "integer"
  definition$sheets$observations$fields$survey$type <- "integer"
  definition$sheets$observations$primary_key <- list("count")
  model <- form.model::as_form_model(definition)
  plan <- prepare_form_export(model, model, "surveys", fixture$sheets,
    fixture$row_rules, fixture$field_rules)
  data <- list(surveys = data.frame(id = 0L), observations = data.frame(survey = -0, count = 3L))

  result <- run_form_export(plan, data)
  expect_identical(result$tables$observations$survey, 0L)
  expect_identical(result$tables$observations$count, 3L)
  expect_identical(result$source_rows$observations[[1L]]$keys$count, 3L)

  invalid <- data
  invalid$observations$survey <- 1
  expect_error(run_form_export(plan, invalid), "observations: parent key has no matching row")
  invalid$observations$survey <- Inf
  expect_error(run_form_export(plan, invalid), "observations parent key: non-finite key")
  invalid$observations$survey <- NA_real_
  expect_error(run_form_export(plan, invalid), "observations parent key: missing or invalid key field")
  invalid$observations <- data$observations[c(1L, 1L), ]
  expect_error(run_form_export(plan, invalid), "observations: duplicate primary key")
  invalid <- data
  invalid$surveys <- data.frame(id = c(0L, 1L))
  expect_error(run_form_export(plan, invalid), "surveys must contain exactly one record")
})

test_that("omitted declarations stay blank and pending or invalid rules block export", {
  fixture <- survey_export_fixture()
  run <- function(sheets, row_rules = fixture$row_rules) {
    plan <- prepare_form_export(fixture$model, fixture$model, "surveys", sheets,
      row_rules, fixture$field_rules)
    run_form_export(plan, fixture$data)
  }

  sheets <- fixture$sheets
  sheets$observations$rows <- list(status = EXPORT_DECLARATION_STATUS_OMITTED)
  result <- run(sheets)
  expect_identical(nrow(result$tables$observations), 0L)
  expect_identical(nrow(result$diagnostics), 0L)
  expect_identical(result$ready_to_write, TRUE)

  sheets$observations$rows <- list(status = EXPORT_DECLARATION_STATUS_PENDING, note = "Review rows")
  result <- run(sheets)
  expect_identical(nrow(result$tables$observations), 0L)
  expect_identical(result$diagnostics$status, EXPORT_DECLARATION_STATUS_PENDING)
  expect_identical(result$diagnostics$message, "Review rows")
  expect_identical(result$ready_to_write, FALSE)

  sheets <- fixture$sheets
  sheets$observations$fields$count <- list(status = EXPORT_DECLARATION_STATUS_OMITTED)
  result <- run(sheets)
  expect_identical(result$tables$observations$count, NA_integer_)
  expect_identical(nrow(result$diagnostics), 0L)
  expect_identical(result$ready_to_write, TRUE)

  sheets$observations$fields$count <- list(status = EXPORT_DECLARATION_STATUS_PENDING, note = "Review count")
  result <- run(sheets)
  expect_identical(result$tables$observations$count, NA_integer_)
  expect_identical(result$diagnostics$field, "count")
  expect_identical(result$diagnostics$status, EXPORT_DECLARATION_STATUS_PENDING)
  expect_identical(result$diagnostics$message, "Review count")
  expect_identical(result$ready_to_write, FALSE)

  sheets <- fixture$sheets
  sheets$observations$rows$rule <- "invalid_indices"
  row_rules <- fixture$row_rules
  row_rules$invalid_indices <- function(inputs, context, parameters) list(nrow(inputs$records) + 1L)
  result <- run(sheets, row_rules)
  expect_identical(nrow(result$tables$observations), 0L)
  expect_identical(result$diagnostics$status, EXPORT_RESULT_STATUS_RULE_ERROR)
  expect_identical(result$diagnostics$message, "Invalid source row indices returned by row rule")
  expect_identical(result$ready_to_write, FALSE)
})

test_that("the finalizer receives the assembled result and returns the final export", {
  fixture <- survey_export_fixture()
  plan <- prepare_form_export(fixture$model, fixture$model, "surveys", fixture$sheets,
    fixture$row_rules, fixture$field_rules)
  calls <- 0L
  resources <- list(increment = 2L)
  finalize <- function(result, supplied_resources) {
    calls <<- calls + 1L
    expect_identical(result$tables$surveys, fixture$data$surveys)
    expect_identical(result$tables$observations, fixture$data$observations)
    expect_identical(result$ready_to_write, TRUE)
    expect_identical(supplied_resources, resources)
    result$tables$observations$count <- result$tables$observations$count + supplied_resources$increment
    result
  }

  result <- run_form_export(plan, fixture$data, resources = resources, finalize = finalize)
  expect_identical(calls, 1L)
  expect_identical(result$tables$observations$count, 5L)
  expect_error(run_form_export(plan, fixture$data, finalize = TRUE), "finalize must be a function or NULL")
})
