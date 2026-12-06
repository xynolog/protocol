open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourceReorderEvent"
    (Author.schema
       ~description:"Emitted when resources are reordered in the browse panel"
       ~type_:[ Object ]
       ~properties:
         [
           ( "oldIndex",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "newIndex",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "oldIndex"; "newIndex" ] ())
