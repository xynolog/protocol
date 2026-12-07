open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RunService"
    (Author.schema ~title:"RunService"
       ~description:
         "One of a knowledge base's own services, which service.run runs: the \
          seven Xynolog services, as \
          definitions/tables/service_telemetry/telemetry.ml names them. The \
          compiler holds the two lists to each other."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "archivist";
           String_literal "dispatcher";
           String_literal "gateway";
           String_literal "librarian";
           String_literal "smelter";
           String_literal "weaver";
           String_literal "worker";
         ]
       ())
