open Xynolog_protocol_schema

let v =
  Author.component "RepresentationRemovedPayload"
    (Author.schema
       ~description:"Payload for yield:representation-removed domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ( "checksum",
             Author.schema
               ~description:"Checksum of the representation to remove"
               ~type_:[ String ] () );
         ]
       ~required:[ "checksum" ] ())
