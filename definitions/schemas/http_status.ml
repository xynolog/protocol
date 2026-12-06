open Xynolog_protocol_schema

let v =
  Author.schema_file "" "HttpStatus"
    (Author.schema
       ~description:
         "An HTTP response's status code, as the tables state one. No API \
          states it, so it is no component."
       ~type_:[ Integer ] ~minimum:1e+02 ~maximum:599. ())
