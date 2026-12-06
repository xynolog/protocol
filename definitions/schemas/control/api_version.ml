open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ApiVersion"
    (Author.schema ~title:"ApiVersion"
       ~description:
         "The group and version of the control API. Every request's params \
          state it; a launcher refuses a version it does not speak with \
          control.unsupported-api-version, and names the ones it does."
       ~type_:[ String ] ~const:(String_literal "control.xynolog.org/v1alpha1")
       ())
