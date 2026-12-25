open Xynolog_protocol_schema

let v =
  Author.component "GatherReferencedByRequest"
    (Author.schema
       ~description:
         "Request for a page of the annotations elsewhere, and the \
          conversations, that refer to a resource. The Librarian answers from \
          the graph."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "motivation",
             Author.schema ~ref_:(Author.ref Motivation.v)
               ~description:
                 "The one motivation the annotations answered have. A \
                  conversation has none, so where one is stated annotations \
                  alone are answered. Where none is, every annotation and \
                  every conversation that refers to the resource is."
               () );
           ( "offset",
             Author.schema
               ~description:
                 "How many of what refers to the resource are passed over \
                  before the page begins."
               ~type_:[ Integer ] ~default:(Int_literal 0) ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The most entries a page has."
               ~type_:[ Integer ] ~default:(Int_literal 50) ~minimum:1.
               ~maximum:1e+02 () );
         ]
       ~required:[ "resourceId" ] ())
