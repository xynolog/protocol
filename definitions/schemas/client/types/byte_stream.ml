open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ByteStream"
    (Author.schema ~title:"ByteStream"
       ~description:
         "Bytes read once, in order, as they arrive, released by whoever holds \
          them."
       ~type_:[ String ] ~format:Binary ~stream:() ())
