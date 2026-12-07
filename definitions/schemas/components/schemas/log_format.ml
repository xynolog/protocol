open Xynolog_protocol_schema

let v =
  Author.component "LogFormat"
    (Author.schema
       ~description:
         "How each log line is written to stdout \
          (definitions/tables/service_telemetry/log_lines.ml): `json`, one \
          JSON object per line; or `simple`, a line of words followed by any \
          metadata as JSON."
       ~type_:[ String ]
       ~enum:[ String_literal "json"; String_literal "simple" ]
       ())
