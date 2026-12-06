open Xynolog_protocol_schema

let v =
  Author.component "YieldUpdateOk"
    (Author.schema
       ~description:
         "Success reply after updating a yielded resource, matched to the \
          originating command by correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema
               ~ref_:(Author.ref Yielded_resource.v)
               ~description:"The updated resource's identity." () );
         ]
       ~required:[ "response" ] ())
