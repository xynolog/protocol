open Xynolog_protocol_schema

let v =
  Author.schema_file "session" "OpenResource"
    (Author.schema ~title:"OpenResource"
       ~description:
         "A resource open in a knowledge base: which resource, the name it is \
          shown by, when it was opened and its place among the others open \
          there. A registry shows them by their places, and two in one place \
          by when each was opened, first first."
       ~type_:[ Object ]
       ~properties:
         [
           ( "id",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource." () );
           ( "name",
             Author.schema ~description:"The name the resource is shown by."
               ~type_:[ String ] () );
           ( "openedAt",
             Author.schema
               ~description:
                 "When the resource was opened, in milliseconds since the Unix \
                  epoch. Opening it again while it is open changes neither \
                  this nor its place."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "order",
             Author.schema
               ~description:
                 "The resource's place among those open in the knowledge base. \
                  One opened is given the place after the last taken, so a \
                  place freed by closing one is not given twice; a move gives \
                  each its place in the new order, counted from 0."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "mediaType",
             Author.schema
               ~description:
                 "The resource's media type, which its icon is chosen by. \
                  Absent when it is not known."
               ~type_:[ String ] () );
           ( "storageUri",
             Author.schema
               ~description:
                 "Where the resource is in the knowledge base's working tree, \
                  as a URI (file://docs/overview.md). Absent when it is not \
                  known."
               ~type_:[ String ] () );
         ]
       ~required:[ "id"; "name"; "openedAt"; "order" ]
       ())
