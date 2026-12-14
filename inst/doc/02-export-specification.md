# 02 - Export specification

An export configuration describes how to produce target rows and field values from a source model, source records and caller inputs. The source and target models define their own sheets, fields and relationships. The export file binds named R callbacks to the target sheets and fields.

## 1 Schema validation {#schema-validation}

`read_form_export()` checks the YAML structure and the combinations of properties used in declarations and input bindings. `prepare_form_export()` checks the declarations against the two models and binds the named callbacks. A YAML error reports the source file and the property path.

[Download the export schema (YAML)](../schema/export-1.0.0.yaml){download="export-1.0.0.yaml"}

## 2 Export at a glance {#export-at-a-glance}

The [survey export configuration](../examples/survey/export.yaml) produces an observation table preview. For the selected survey, the row rule selects its observation records. The field rules copy the survey ID and the observation count.

```yaml
schema_version: "1.0.0"
source:
  root: surveys
sheets:
  observations:
    rows:
      rule: each
      inputs:
        records: {sheet: observations, within: surveys}
    fields:
      survey:
        rule: copy
        inputs:
          value: {sheet: surveys, field: id}
      count:
        rule: copy
        inputs:
          value: {field: count}
```

Here `each` and `copy` name callbacks registered by the caller. The example uses the packaged [source table model](../examples/survey/form-source.yaml) for both sides of the preview.

## 3 File structure {#file-structure}

The top-level properties select the format, the source root and the target sheets to populate.

Table: Syntax of the export file

| Property                   | Required | Purpose                                     |
| -------------------------- | -------- | ------------------------------------------- |
| `schema_version`           | Yes      | Selects the export YAML format.             |
| [`source`](#source-root)   | Yes      | Identifies the selected source root.        |
| [`sheets`](#target-sheets) | Yes      | Declares how to populate the target sheets. |

Use the string `"1.0.0"` for `schema_version`. Sheet, field and rule identifiers start with an ASCII letter and can then contain letters, digits, dots, underscores or hyphens.

## 4 Source root (`source`) {#source-root}

A run starts from one selected source record. The root must identify a source table with a primary key and without a parent key. Its supplied data frame must contain exactly one record. Other supplied source tables follow their model’s columns and key relationships.

Table: Syntax of `source`

| Property | Required | Purpose                                             |
| -------- | -------- | --------------------------------------------------- |
| `root`   | Yes      | Names the source sheet holding the selected record. |

The survey export starts in `surveys`.

```yaml
source:
  root: surveys
```

## 5 Target sheets (`sheets`) {#target-sheets}

Declare at least one target sheet. Use each target model sheet name as a key under `sheets`. A sheet uses either explicit row and field rules or a fixed-cell input block.

Table: Syntax of a target sheet entry

| Property                              | Required                     | Purpose                                        |
| ------------------------------------- | ---------------------------- | ---------------------------------------------- |
| [`rows`](#row-declaration)            | With explicit field rules    | Selects the source rows for each target row.   |
| [`fields`](#field-declarations)       | With explicit row rules      | Populates the writable target fields.          |
| [`fields_from`](#fields-from)         | For a fixed-cell input block | Fills fixed cells from a caller input section. |
| [`preserve_fields`](#preserve-fields) | No                           | Preserves specified cells in the template.     |

### 5.1 Row declaration (`rows`) {#row-declaration}

An active row declaration names a registered row rule and binds an input called `records` to a source data frame. The callback selects zero or more groups from that frame, one group per output row. A fixed-cell sheet needs exactly one output row when its row rule runs.

In the survey, `records` selects `observations` related to the root `surveys` record.

```yaml
rows:
  rule: each
  inputs:
    records: {sheet: observations, within: surveys}
```

### 5.2 Field declarations (`fields`) {#field-declarations}

Provide a declaration for every writable field in the target sheet. Use the field names from the target model. With explicit rules, the engine expects the `fields` mapping even when the row declaration omits the table.

The survey count rule copies `count` from the selected observation row.

```yaml
fields:
  count:
    rule: copy
    inputs:
      value: {field: count}
```

### 5.3 Fixed-cell input block (`fields_from`) {#fields-from}

Use `fields_from` for a `cells` sheet to populate its writable fields by name from the named list in the caller’s `inputs`. This form replaces both `rows` and `fields`. Missing field values leave blank cells. Supplied values of the wrong type produce diagnostics.

For example, the survey workbook’s `Metadata` sheet can read a list supplied as `inputs$metadata`.

```yaml
sheets:
  Metadata:
    fields_from: metadata
```

### 5.4 Preserved cells (`preserve_fields`) {#preserve-fields}

Use a non-empty list of distinct field names on a `cells` sheet. These fields are excluded from the writable fields so the workbook writer can keep the values in the template.

This variant keeps `Metadata.comment` from the template and fills the remaining fields from the caller’s `metadata` list.

```yaml
sheets:
  Metadata:
    fields_from: metadata
    preserve_fields: [comment]
```

## 6 Rule declarations {#rule-declarations}

The row declaration and each field declaration use the same properties. The position of the declaration determines which callback list is used.

Table: Syntax of a rule declaration

| Property                         | Required                                   | Purpose                                         |
| -------------------------------- | ------------------------------------------ | ----------------------------------------------- |
| [`status`](#declaration-status)  | For a row declaration that names no rule   | Controls whether the callback runs.             |
| [`rule`](#rule-name)             | For an active row declaration              | Selects a registered callback.                  |
| [`inputs`](#input-bindings)      | For `records` in an active row declaration | Defines the named arguments passed as inputs.   |
| [`parameters`](#rule-parameters) | No                                         | Supplies static values to the callback.         |
| [`note`](#rule-note)             | No                                         | Documents the declaration or why it is skipped. |

### 6.1 Declaration status (`status`) {#declaration-status}

Use a declaration status to select what happens when the export reaches a row or field.

Table: Declaration statuses

| Status        | Effect                                                           |
| ------------- | ---------------------------------------------------------------- |
| `specified`   | Runs the named row or field rule.                                |
| `pending`     | Skips the rule and reports a pending decision or implementation. |
| `unavailable` | Skips the rule and reports unavailable source information.       |
| `omitted`     | Leaves the field blank or the table empty without a diagnostic.  |

A row declaration may use `omitted` for a table. Fixed-cell sheets can omit individual fields.

For example, this declaration exports no observation rows.

```yaml
sheets:
  observations:
    rows: {status: omitted}
    fields:
      survey: {status: omitted}
      count: {status: omitted}
```

> **Convention over configuration**
>
> Field rules default to `specified`. For a row declaration, naming a rule also makes `specified` the default.

### 6.2 Callback name (`rule`) {#rule-name}

The caller registers row callbacks in `row_rules` and field callbacks in `field_rules`. Name the row callback explicitly for a specified row rule.

> **Convention over configuration**
>
> For a specified field rule, optionally omit `rule` to select the callback with the exact target field name.

### 6.3 Callback parameters (`parameters`) {#rule-parameters}

Provide a mapping of values passed unchanged to the callback in its `parameters` argument. The callback defines the accepted keys and values.

For example, a consumer callback can accept a fixed rounding precision along with a bound source value.

```yaml
rule: round_count
inputs:
  value: {field: count}
parameters:
  digits: 0
```

### 6.4 Note (`note`) {#rule-note}

Use text to explain a declaration. For `pending` or `unavailable`, the note is used as the diagnostic message when the declaration is encountered.

## 7 Input bindings (`inputs`) {#input-bindings}

Each name under `inputs` defines one argument for the callback. Choose a caller input, a target field definition or source data.

Table: Syntax of an input binding

| Property | Applies to              | Purpose                                                  |
| -------- | ----------------------- | -------------------------------------------------------- |
| `input`  | Caller input            | Names an entry in the caller’s input list.               |
| `model`  | Target field definition | Selects `target` for a field definition.                 |
| `sheet`  | Source or target        | Names the sheet to read.                                 |
| `field`  | Source or target        | Selects a source field or identifies a target field.     |
| `fields` | Source                  | Selects an ordered, non-empty list of source columns.    |
| `within` | Source                  | Selects the record or ancestor that scopes related rows. |

### 7.1 Caller input (`input`) {#caller-input}

Use `input` on its own. It reads the named value from the list passed to `run_form_export()`.

For example, the callback receives the caller’s `reporting_country` value as `inputs$country`.

```yaml
inputs:
  country: {input: reporting_country}
```

### 7.2 Target field definition (`model`) {#target-model-input}

Use `model: target` together with `sheet` and `field`. The callback receives the target field definition.

For example, this input reads the definition of the target observation count.

```yaml
inputs:
  target_field: {model: target, sheet: observations, field: count}
```

### 7.3 Source data (`sheet`, `field`, `fields`, `within`) {#source-data-input}

A row rule names the source sheet in each source binding. A field rule can follow the source row to a parent sheet. Use `within` to select related descendants under a record or ancestor through the model’s parent keys.

With `field`, the callback receives a vector. Omitting `within` in a single-field binding requires exactly one source row. With `fields`, it receives a data frame of the selected columns. When both field selectors are omitted, it receives all columns. Choose either `field` or `fields`, and list distinct names in `fields`.

The survey field rule reads its parent survey identifier and the current observation’s count.

```yaml
inputs:
  survey_id: {sheet: surveys, field: id}
  count: {field: count}
```

> **Convention over configuration**
>
> A field rule can omit `sheet` to use the source sheet in `rows.inputs.records.sheet`.

## 8 Execution and diagnostics {#execution-and-diagnostics}

Both kinds of callbacks receive `inputs`, `context` and `parameters`. Row callbacks return a list of integer index vectors into their `records` data frame. Field callbacks return a typed scalar, a missing value or a result with an explicit status. These return values belong to the R API.

Table: Field callback outcomes

| Outcome                    | Effect                                                    |
| -------------------------- | --------------------------------------------------------- |
| Typed scalar or `resolved` | Supplies a value for the target field.                    |
| Missing value or `omitted` | Leaves the field blank without a diagnostic.              |
| `warning` with a value     | Keeps the value and reports a non-blocking diagnostic.    |
| `unresolved`               | Leaves the field blank and reports a blocking diagnostic. |

The engine reports callback errors or incompatible results as diagnostics. A result is ready to write when it covers all target sheets and has no blocking export diagnostics. Use form validation to check required fields and other constraints on the exported data.

## 9 What’s next? {#whats-next}

See the [example files and schemas](03-example-files-and-schemas.html) for the survey models, queries and workbook templates, and the [export API](reference/prepare_form_export.html) for callback contracts.
