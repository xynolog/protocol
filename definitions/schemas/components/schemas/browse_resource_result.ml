open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourceResult"
    (Author.schema
       ~description:
         "A resource's descriptor, and the sequence number of the last of its \
          events the descriptor reflects. Its annotations are not here: their \
          number follows the document's, so they are read over HTTP (`GET \
          /resources/{id}/annotations`)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "resource",
                     Author.schema ~ref_:(Author.ref Resource_descriptor.v) ()
                   );
                   ( "lastSequence",
                     Author.schema
                       ~description:
                         "The sequence number of the resource's last event. A \
                          graph read that follows a write waits for the graph \
                          projection to reach it."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "resource"; "lastSequence" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "response" ] ())
