open Xynolog_protocol_schema

let v =
  Author.component "ResourceUpdatedPayload"
    (Author.schema ~description:"Payload for yield:updated domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ( "contentChecksum",
             Author.schema ~description:"SHA-256 of new content"
               ~type_:[ String ] () );
           ( "contentByteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "contentChecksum" ] ())
