open Xynolog_protocol_schema

let v =
  Author.component "YieldCloneResourceRequest"
    (Author.schema
       ~description:
         "Bus command to request cloning a resource using a clone token."
       ~type_:[ Object ]
       ~properties:[ ("token", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "token" ] ())
