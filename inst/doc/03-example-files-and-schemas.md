# 03 - Example files and schemas

Download the files used to load survey data from SQL, prepare an export and work with Excel forms.

## Get the resources

[Download all schemas and examples (ZIP)](https://ultreia-io.github.io/form.tools/form.tools-resources.zip).

Keep the `examples/survey/` directory together so the SQL loader can find the queries.

## Schemas

The `schema/` directory contains the two YAML schemas used in the examples.

| File | Purpose |
| --- | --- |
| [`form-model-1.0.0.yaml`](https://ultreia-io.github.io/form.tools/schema/form-model-1.0.0.yaml) | Defines the structure of the SQL source model and the workbook model. |
| [`export-1.0.0.yaml`](../schema/export-1.0.0.yaml) | Defines the row and field rules for an export. |

See the [form model specification](https://ultreia-io.github.io/form.model/02-form-model.html) and the [export specification](02-export-specification.html) for the YAML properties.

## Example downloads

All paths below are relative to `examples/survey/`. The [README](https://ultreia-io.github.io/form.tools/examples/survey/README.md) describes how the files fit together.

### SQL loading and export

These files come from `form.tools`. The SQLite queries each take the same survey ID as a bound parameter.

| File | Purpose |
| --- | --- |
| [`form-source.yaml`](../examples/survey/form-source.yaml) | Defines the source tables and their columns. |
| [`queries/surveys.sql`](../examples/survey/queries/surveys.sql) | Selects the requested survey. |
| [`queries/observations.sql`](../examples/survey/queries/observations.sql) | Selects the observations for that survey. |
| [`export.yaml`](../examples/survey/export.yaml) | Selects rows and copies field values into an export preview. |

### Workbook operations

These files come from `form.model`. The workbook examples use a separate model from the SQL export preview.

| File | Purpose |
| --- | --- |
| [`form-model.yaml`](https://ultreia-io.github.io/form.tools/examples/survey/form-model.yaml) | Defines the sheets and fields in the workbook. |
| [`form.xlsx`](https://ultreia-io.github.io/form.tools/examples/survey/form.xlsx) | Provides a populated workbook to split. |
| [`form-empty.xlsx`](https://ultreia-io.github.io/form.tools/examples/survey/form-empty.xlsx) | Provides the template for writing new workbooks. |
