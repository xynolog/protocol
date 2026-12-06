open Xynolog_protocol_schema

let v =
  Author.component "JobProgressLoading"
    (Author.schema ~description:"Loading the resource content."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "loading" ]
               () );
         ]
       ~required:[ "code" ] ())
