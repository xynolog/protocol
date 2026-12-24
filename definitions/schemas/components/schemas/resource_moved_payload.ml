open Xynolog_protocol_schema

let v =
  Author.component "ResourceMovedPayload"
    (Author.schema ~description:"Payload for yield:moved domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ( "fromUri",
             Author.schema
               ~description:
                 "Previous file:// URI: the `storageUri` of the representation \
                  that moved."
               ~type_:[ String ] () );
           ( "toUri",
             Author.schema ~description:"New file:// URI" ~type_:[ String ] ()
           );
         ]
       ~required:[ "fromUri"; "toUri" ] ())
