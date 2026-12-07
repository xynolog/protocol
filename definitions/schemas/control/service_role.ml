open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ServiceRole"
    (Author.schema ~title:"ServiceRole"
       ~description:
         "One service of a stack, as xynolog status names it: its role, \
          whatever product fills it. Each is in one ServiceGroup, as \
          definitions/tables/control/service_groups.ml states, and these are \
          in that table's order. The compiler holds the two to each other, and \
          RunService's to these."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "gateway";
           String_literal "archivist";
           String_literal "dispatcher";
           String_literal "messaging";
           String_literal "librarian";
           String_literal "smelter";
           String_literal "weaver";
           String_literal "graph";
           String_literal "vectors";
           String_literal "identity";
           String_literal "identity-store";
           String_literal "browser";
           String_literal "worker";
           String_literal "inference";
           String_literal "embedding";
           String_literal "collector";
           String_literal "traces";
           String_literal "metrics";
         ]
       ())
