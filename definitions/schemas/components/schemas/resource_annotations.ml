open Xynolog_protocol_schema

let v =
  Author.component "ResourceAnnotations"
    (Author.schema
       ~description:
         "The annotations on one resource, as its materialized view holds them."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "annotations",
             Author.schema
               ~description:
                 "Each annotation as the `mark:added` event that recorded it \
                  carried it, with the body changes recorded since applied. In \
                  the order they were first recorded."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Annotation.v) ())
               () );
           ( "version",
             Author.schema
               ~description:
                 "How many of the resource's events the view has applied."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "updatedAt",
             Author.schema
               ~description:
                 "The timestamp of the last event applied; the empty string \
                  before any."
               ~type_:[ String ] () );
         ]
       ~required:[ "resourceId"; "annotations"; "version"; "updatedAt" ]
       ~additional_properties:(Boolean_schema false) ())
