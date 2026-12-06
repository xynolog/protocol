open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RequestId"
    (Author.schema ~title:"RequestId"
       ~description:
         "The request a notification is about: the JSON-RPC id its client gave \
          it, as the client gave it."
       ~type_:[ String; Integer ] ~minimum:(-9007199254740991.)
       ~maximum:9007199254740991. ())
