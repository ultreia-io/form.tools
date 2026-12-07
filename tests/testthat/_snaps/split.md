# splitting requires an explicit output directory

    Code
      split_form_workbook(example$source, example$model, "Observations", example$
        template, shared_sheets = "Equipment")
    Condition
      Error:
      ! Supply an output path in the 'directory' argument

