open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Image"
    (Author.schema ~title:"Image"
       ~description:
         "The container image a service runs, as a registry names it: \
          `ghcr.io/xynolog/xynolog-gateway:26.12.0`."
       ~type_:[ String ] ~min_length:1 ())
