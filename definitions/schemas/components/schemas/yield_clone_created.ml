open Xynolog_protocol_schema

let v =
  Author.component "YieldCloneCreated"
    (Author.schema
       ~description:"Success response after creating a cloned resource."
       ~type_:[ Object ]
       ~properties:
         [
           ("response", Author.schema ~ref_:(Author.ref Yielded_resource.v) ());
         ]
       ~required:[ "response" ] ())
