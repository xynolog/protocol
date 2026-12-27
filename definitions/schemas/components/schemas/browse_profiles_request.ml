open Xynolog_protocol_schema

let v =
  Author.component "BrowseProfilesRequest"
    (Author.schema
       ~description:
         "Asks who some principals are, or who everybody is that the knowledge \
          base knows by name."
       ~type_:[ Object ]
       ~properties:
         [
           ( "dids",
             Author.schema
               ~description:
                 "The principals asked after. A reader that has more asks in \
                  parts. Absent: everybody."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref User_id.v) ())
               ~min_items:1 ~max_items:500 ~unique_items:true () );
         ]
       ~required:[] ~additional_properties:(Boolean_schema false) ())
