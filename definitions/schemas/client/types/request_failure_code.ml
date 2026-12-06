open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "RequestFailureCode"
    (Author.schema ~title:"RequestFailureCode"
       ~description:
         "Why a request of a client failed: a live query, a cache's load, or a \
          read asked afresh. A request over the bus fails with a code of \
          `busRequest`; one its transport could not carry, or one over HTTP, \
          with a code of `transport`. Each SDK's errors of those two \
          vocabularies carry it, as each states them."
       ~type_:[ String ]
       ~codes:[ "busRequest"; "transport" ]
       ())
