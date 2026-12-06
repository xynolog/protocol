open Xynolog_protocol_schema

let v =
  Author.component "StatusResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ("status", Author.schema ~type_:[ String ] ());
           ("version", Author.schema ~type_:[ String ] ());
           ( "features",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ("semanticContent", Author.schema ~type_:[ String ] ());
                   ("collaboration", Author.schema ~type_:[ String ] ());
                 ]
               ~required:[ "semanticContent"; "collaboration" ]
               () );
           ("message", Author.schema ~type_:[ String ] ());
           ("authenticatedAs", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "status"; "version"; "features"; "message" ]
       ())
