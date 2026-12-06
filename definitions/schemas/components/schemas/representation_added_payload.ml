open Xynolog_protocol_schema

let v =
  Author.component "RepresentationAddedPayload"
    (Author.schema
       ~description:"Payload for yield:representation-added domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ( "representation",
             Author.schema ~ref_:(Author.ref Representation.v) () );
         ]
       ~required:[ "representation" ] ())
