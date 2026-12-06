open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Cancelled"
    (Author.schema ~title:"Cancelled"
       ~description:
         "The client gives up on one of its requests. The launcher answers \
          that request with control.cancelled, unless it has answered it \
          already; a cancellation of a request it does not know is ignored."
       ~type_:[ Object ]
       ~properties:
         [
           ("requestId", Author.schema ~ref_:(Author.ref Request_id.v) ());
           ( "reason",
             Author.schema ~description:"Why, for the launcher's diagnostics."
               ~type_:[ String ] () );
         ]
       ~required:[ "requestId" ] ~additional_properties:(Boolean_schema false)
       ())
