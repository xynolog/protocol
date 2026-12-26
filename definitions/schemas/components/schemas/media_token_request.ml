open Xynolog_protocol_schema

let v =
  Author.component "MediaTokenRequest"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource whose file the token opens." () );
           ( "checksum",
             Author.schema
               ~description:
                 "The one file of it that the token opens: the `checksum` of \
                  its Representation. Whether the resource has it is not \
                  looked up."
               ~type_:[ String ]
               ~pattern:("^" ^ Representation.checksum ^ "$")
               () );
         ]
       ~required:[ "resourceId"; "checksum" ]
       ())
