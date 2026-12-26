open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ScopedChannelName"
    (Author.schema ~title:"ScopedChannelName"
       ~description:
         "A channel a resource's scope carries, by its name: each of \
          definitions/tables/bus/registry.ml's channels that its \
          `audience.scoped` lists, in the registry's order. One is read for a \
          resource."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "yield:representation-added";
           String_literal "yield:representation-removed";
           String_literal "mark:added";
           String_literal "mark:removed";
           String_literal "mark:body-updated";
           String_literal "mark:entity-tag-added";
           String_literal "mark:entity-tag-removed";
           String_literal "mark:archived";
           String_literal "mark:unarchived";
           String_literal "job:started";
           String_literal "job:assigned";
           String_literal "job:cancel-accepted";
           String_literal "job:released";
           String_literal "job:completed";
           String_literal "job:failed";
           String_literal "job:cancelled";
         ]
       ())
