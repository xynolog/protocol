open Xynolog_protocol_schema

let v =
  Author.component "CreateResourceResponse"
    (Author.schema
       ~description:
         "The id of the resource an upload created. The Archivist answers it \
          (200) once it has stored the bytes and recorded the resource, and \
          the gateway forwards it (202), so the id is the one the record \
          minted and its creation event is persisted. What remains \
          asynchronous is downstream projection: graph, views and vectors \
          settle afterwards."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The id of the newly created resource, as the record minted \
                  it."
               () );
         ]
       ~required:[ "resourceId" ] ())
