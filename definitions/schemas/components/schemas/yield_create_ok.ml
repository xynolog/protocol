open Xynolog_protocol_schema

let v =
  Author.component "YieldCreateOk"
    (Author.schema
       ~description:
         "Success reply after creating a yielded resource, matched to the \
          originating command by correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema
               ~ref_:(Author.ref Yielded_resource.v)
               ~description:"The created resource's identity." () );
         ]
       ~required:[ "response" ] ())
