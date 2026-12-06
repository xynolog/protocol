open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "CacheStatus"
    (Author.schema ~title:"CacheStatus"
       ~description:
         "Where a live query's key stands (contract/CACHE-SEMANTICS.md): \
          pending, with no value yet; ready, with a stored value; or failed, a \
          value-less key's failure, which is an emission and not the stream's \
          end."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "pending";
           String_literal "ready";
           String_literal "failed";
         ]
       ())
