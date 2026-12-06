open Xynolog_protocol_schema

let v =
  Author.component "GatherReferencedByRequest"
    (Author.schema
       ~description:
         "Request for the annotations elsewhere that refer to a resource. The \
          Librarian answers from the graph."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "motivation",
             Author.schema ~ref_:(Author.ref Motivation.v)
               ~description:
                 "The one motivation the annotations answered have. Every \
                  annotation that refers to the resource is answered where \
                  none is stated."
               () );
         ]
       ~required:[ "resourceId" ] ())
