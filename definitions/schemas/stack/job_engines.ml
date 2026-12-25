open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "JobEngines"
    (Archivist_engines.jobs ~title:"JobEngines" ())
